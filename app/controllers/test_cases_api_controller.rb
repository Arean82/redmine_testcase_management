# JSON API for test cases.
#
# Authentication uses Redmine's standard REST API authentication
# (API key or HTTP basic), see Setting.rest_api_enabled.
#
#   GET    /projects/:project_id/test_cases.json
#   POST   /projects/:project_id/test_cases.json
#   GET    /projects/:project_id/test_cases/:id.json
#   PATCH  /projects/:project_id/test_cases/:id.json
#   DELETE /projects/:project_id/test_cases/:id.json
class TestCasesApiController < ApplicationController
  accept_api_auth :index, :show, :create, :update, :destroy

  before_action :find_project_by_project_id
  before_action :find_test_case, :only => [:show, :update, :destroy]

  def index
    return unless authorize_test_cases!(:view_test_cases)

    limit = params.fetch(:limit, 100).to_i.clamp(1, 500)
    offset = params.fetch(:offset, 0).to_i.clamp(0, 1_000_000)

    scope = TestCase.visible.where(:project_id => @project.id).order(:id)
    total = scope.count
    test_cases = scope.offset(offset).limit(limit).to_a

    render :json => {
      :test_cases => test_cases.map { |test_case| serialize(test_case) },
      :total_count => total,
      :offset => offset,
      :limit => limit
    }
  end

  def show
    return unless authorize_test_cases!(:view_test_cases)

    render :json => serialize(@test_case)
  end

  def create
    return unless authorize_test_cases!(:add_test_cases)

    @test_case = TestCase.new(test_case_attributes)
    @test_case.project = @project
    @test_case.user ||= User.current

    if @test_case.save
      render :json => serialize(@test_case), :status => :created,
             :location => project_test_case_path(@project, @test_case, :format => 'json')
    else
      render_validation_errors(@test_case)
    end
  end

  def update
    return unless authorize_test_cases!(:edit_test_cases)
    return render_forbidden unless @test_case.editable?

    if @test_case.update(test_case_attributes)
      render :json => serialize(@test_case)
    else
      render_validation_errors(@test_case)
    end
  end

  def destroy
    return unless authorize_test_cases!(:delete_test_cases)
    return render_forbidden unless @test_case.deletable?

    if @test_case.destroy
      head :no_content
    else
      render :json => { :errors => @test_case.errors.full_messages }, :status => :unprocessable_entity
    end
  end

  private

  def find_test_case
    @test_case = TestCase.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render :json => { :errors => [l(:error_test_case_not_found)] }, :status => :not_found
  end

  def authorize_test_cases!(permission)
    # Match Redmine's API convention: missing credentials are 401, while an
    # authenticated user without the permission gets 403.
    unless User.current.logged?
      render :json => { :errors => [l(:notice_not_authorized)] }, :status => :unauthorized
      return false
    end

    return true if User.current.allowed_to?(permission, @project)

    render :json => { :errors => [l(:notice_not_authorized)] }, :status => :forbidden
    false
  end

  def render_forbidden
    render :json => { :errors => [l(:notice_not_authorized)] }, :status => :forbidden
  end

  def test_case_attributes
    permitted = params.fetch(:test_case, {}).permit(
      :name, :scenario, :expected, :environment, :case_state, :priority, :user_id,
      :test_case_steps_attributes => [:id, :position, :action, :expected_result,
                                      :test_data, :notes, :_destroy]
    )
    permitted.to_h
  end

  def serialize(test_case)
    {
      :id => test_case.id,
      :project => { :id => test_case.project_id, :name => test_case.project&.name },
      :name => test_case.name,
      :scenario => test_case.scenario,
      :expected => test_case.expected,
      :environment => test_case.environment,
      :case_state => test_case.case_state,
      :priority => test_case.priority,
      :user => { :id => test_case.user_id, :name => test_case.user&.name },
      :created_on => test_case.created_at,
      :updated_on => test_case.updated_at,
      :steps => test_case.test_case_steps.order(:position).map do |step|
        {
          :id => step.id,
          :position => step.position,
          :action => step.action,
          :expected_result => step.expected_result,
          :test_data => step.test_data,
          :notes => step.notes
        }
      end
    }
  end
end
