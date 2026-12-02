# JSON API for test case executions.
#
#   GET    /projects/:project_id/test_case_executions.json
#   POST   /projects/:project_id/test_case_executions.json
#   GET    /projects/:project_id/test_case_executions/:id.json
#   PATCH  /projects/:project_id/test_case_executions/:id.json
#   DELETE /projects/:project_id/test_case_executions/:id.json
#   POST   /projects/:project_id/test_case_executions/ingest  (JUnit XML)
class TestCaseExecutionsApiController < ApplicationController
  accept_api_auth :index, :show, :create, :update, :destroy, :ingest

  before_action :find_project_by_project_id
  before_action :find_execution, :only => [:show, :update, :destroy]

  def index
    return unless authorize_executions!(:view_test_case_executions)

    limit = params.fetch(:limit, 100).to_i.clamp(1, 500)
    offset = params.fetch(:offset, 0).to_i.clamp(0, 1_000_000)

    scope = TestCaseExecution.where(:project_id => @project.id).order(:id)
    total = scope.count
    executions = scope.offset(offset).limit(limit).to_a

    render :json => {
      :test_case_executions => executions.map { |execution| serialize(execution) },
      :total_count => total,
      :offset => offset,
      :limit => limit
    }
  end

  def show
    return unless authorize_executions!(:view_test_case_executions)

    render :json => serialize(@execution)
  end

  def create
    return unless authorize_executions!(:add_test_case_executions)

    @execution = TestCaseExecution.new(execution_attributes)
    @execution.project = @project
    @execution.executor ||= User.current

    if @execution.save
      render :json => serialize(@execution), :status => :created,
             :location => project_test_case_execution_path(@project, @execution, :format => 'json')
    else
      render_validation_errors(@execution)
    end
  end

  # Imports a JUnit XML report (``<testsuites>``/``<testsuite>``/``<testcase>``)
  # as test case executions. Results are matched to test cases by name within
  # the project, or by an explicit ``test_case_id`` attribute. Re-posting the
  # same run id updates the existing executions instead of duplicating them.
  def ingest
    return unless authorize_executions!(:add_test_case_executions)

    xml = params[:junit].presence || params[:xml].presence || request.raw_post.presence
    if xml.blank?
      render :json => { :errors => [l(:error_junit_payload_missing)] }, :status => :unprocessable_entity
      return
    end
    if xml.bytesize > MAX_INGEST_BYTES
      render :json => { :errors => [l(:error_junit_payload_too_large)] }, :status => :payload_too_large
      return
    end

    plan = find_ingest_plan(xml)
    unless plan
      render :json => { :errors => [l(:error_test_plan_not_found)] }, :status => :unprocessable_entity
      return
    end

    result = ingest_junit(xml, plan)
    render :json => result, :status => :ok
  rescue Nokogiri::XML::SyntaxError
    render :json => { :errors => [l(:error_junit_payload_invalid)] }, :status => :unprocessable_entity
  end

  def update
    return unless authorize_executions!(:edit_test_case_executions)

    if @execution.update(execution_attributes)
      render :json => serialize(@execution)
    else
      render_validation_errors(@execution)
    end
  end

  def destroy
    return unless authorize_executions!(:delete_test_case_executions)

    if @execution.destroy
      head :no_content
    else
      render :json => { :errors => @execution.errors.full_messages }, :status => :unprocessable_entity
    end
  end

  private

  def find_execution
    @execution = TestCaseExecution.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render :json => { :errors => [l(:error_test_case_execution_not_found)] }, :status => :not_found
  end

  def authorize_executions!(permission)
    unless User.current.logged?
      render :json => { :errors => [l(:notice_not_authorized)] }, :status => :unauthorized
      return false
    end
    return true if User.current.allowed_to?(permission, @project)

    render :json => { :errors => [l(:notice_not_authorized)] }, :status => :forbidden
    false
  end

  MAX_INGEST_BYTES = 5 * 1024 * 1024
  MAX_INGEST_CASES = 5000

  def find_ingest_plan(xml)
    plan_id = params[:test_plan_id].presence
    if plan_id.blank?
      doc = Nokogiri::XML(xml) { |config| config.strict }
      plan_id = doc.root['plan_id'] || doc.at_xpath('//testsuite/@plan_id')&.value
    end
    return nil if plan_id.blank?

    TestPlan.where(:project_id => @project.id).find_by(:id => plan_id)
  end

  def ingest_junit(xml, plan)
    doc = Nokogiri::XML(xml) { |config| config.strict }
    run_id = params[:external_run_id].presence || doc.root['id'] || doc.root['name']
    build_url = params[:build_url].presence
    cases = doc.xpath('//testcase').first(MAX_INGEST_CASES)

    created = 0
    updated = 0
    unmatched = []
    failures = []

    cases.each do |node|
      test_case = resolve_ingest_test_case(node)
      if test_case.nil?
        unmatched << node['name']
        next
      end

      execution = TestCaseExecution.find_or_initialize_by(
        :project_id => @project.id,
        :test_plan_id => plan.id,
        :test_case_id => test_case.id,
        :external_run_id => run_id.to_s
      )
      execution.executor_id ||= User.current.id
      execution.automation_source ||= 'junit'
      execution.build_url = build_url if build_url
      execution.status = junit_status(node)
      execution.execution_date = Time.zone.now
      execution.duration_seconds = (node['time'].to_f * 1000).round if node['time'].present?
      execution.comment = junit_comment(node)

      if execution.save
        execution.previously_new_record? ? created += 1 : updated += 1
      else
        failures << { :name => node['name'], :errors => execution.errors.full_messages }
      end
    end

    {
      :test_plan_id => plan.id,
      :external_run_id => run_id,
      :total => cases.size,
      :created => created,
      :updated => updated,
      :unmatched => unmatched.first(50),
      :unmatched_count => unmatched.size,
      :failures => failures.first(50),
      :failures_count => failures.size
    }
  end

  def resolve_ingest_test_case(node)
    scope = TestCase.where(:project_id => @project.id)
    return scope.find_by(:id => node['test_case_id']) if node['test_case_id'].present?

    name = node['name'].to_s.strip
    return nil if name.blank?

    scope.where('LOWER(name) = ?', name.downcase).first
  end

  def junit_status(node)
    key =
      if node.at_xpath('./failure|./error')
        'failed'
      elsif node.at_xpath('./skipped')
        'not_applicable'
      else
        'passed'
      end
    TestExecutionStatus.by_key(key).first ||
      TestExecutionStatus.by_key('passed').first ||
      TestExecutionStatus.first
  end

  def junit_comment(node)
    problem = node.at_xpath('./failure|./error|./skipped')
    return nil if problem.nil?

    text = problem['message'].presence || problem.text.presence
    text&.strip&.truncate(1000)
  end

  def execution_attributes
    params.fetch(:test_case_execution, {}).permit(
      :test_plan_id, :test_plan_case_id, :test_case_id, :status_id,
      :executor_id, :comment, :execution_date, :defect_issue_id,
      # CI / automation metadata, so build results can be pushed straight in.
      :automation_source, :external_run_id, :build_url, :duration_seconds
    ).to_h
  end

  def serialize(execution)
    {
      :id => execution.id,
      :project => { :id => execution.project_id, :name => execution.project&.name },
      :test_plan_id => execution.test_plan_id,
      :test_case_id => execution.test_case_id,
      :test_plan_case_id => execution.test_plan_case_id,
      :status => { :id => execution.status_id, :key => execution.status&.key, :name => execution.status&.name },
      :executor => { :id => execution.executor_id, :name => execution.executor&.name },
      :comment => execution.comment,
      :execution_date => execution.execution_date,
      :defect_issue_id => execution.defect_issue_id,
      :automation_source => execution.automation_source,
      :external_run_id => execution.external_run_id,
      :build_url => execution.build_url,
      :duration_seconds => execution.duration_seconds
    }
  end
end
