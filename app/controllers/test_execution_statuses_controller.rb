# Project-level catalogue of execution statuses. The six system statuses
# (project_id IS NULL) are seeded and shown read-only; projects can add, edit
# and delete their own statuses.
class TestExecutionStatusesController < ApplicationController
  accept_api_auth :index, :create, :update, :destroy

  include ApplicationsHelper

  before_action :find_project_id
  before_action :authorize_manage_settings
  before_action :find_status, :only => [:edit, :update, :destroy]

  def index
    @statuses = TestExecutionStatus.system.ordered.to_a +
                TestExecutionStatus.where(:project_id => @project.id).ordered.to_a
    @test_execution_status = TestExecutionStatus.new(:project_id => @project.id)

    respond_to do |format|
      format.html
      format.json { render :json => @statuses.map { |status| status_json(status) } }
    end
  end

  def create
    @test_execution_status = TestExecutionStatus.new(:project_id => @project.id)
    @test_execution_status.safe_attributes = status_attributes
    @test_execution_status.key = derived_key(@test_execution_status.name)
    @test_execution_status.category ||= 'pending'

    if @test_execution_status.save
      flash[:notice] = l(:notice_successful_create)
      return respond_created do
        render :json => status_json(@test_execution_status), :status => :created
      end
    else
      @statuses = TestExecutionStatus.system.ordered.to_a +
                  TestExecutionStatus.where(:project_id => @project.id).ordered.to_a
      respond_to do |format|
        format.html { render :index, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_execution_status.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def edit; end

  def update
    @test_execution_status.safe_attributes = status_attributes
    if @test_execution_status.save
      flash[:notice] = l(:notice_successful_update)
      return respond_created do
        render :json => status_json(@test_execution_status)
      end
    else
      respond_to do |format|
        format.html { render :edit, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_execution_status.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def destroy
    if @test_execution_status.destroy
      flash[:notice] = l(:notice_successful_delete)
    else
      # Statuses that are still referenced by executions must not disappear.
      flash[:error] = @test_execution_status.errors.full_messages.join(', ').presence ||
                      l(:error_delete_failure)
      return respond_delete_failed
    end

    respond_to do |format|
      format.html { redirect_to project_test_execution_statuses_path(@project) }
      format.json { head :no_content }
    end
  end

  private

  def respond_created
    respond_to do |format|
      format.html { redirect_to project_test_execution_statuses_path(@project) }
      format.json { yield }
    end
  end

  def respond_delete_failed
    respond_to do |format|
      format.html { redirect_to project_test_execution_statuses_path(@project) }
      format.json { render :json => { :errors => @test_execution_status.errors.full_messages }, :status => :unprocessable_entity }
    end
  end

  def status_json(status)
    {
      :id => status.id,
      :project_id => status.project_id,
      :key => status.key,
      :name => status.name,
      :category => status.category,
      :position => status.position,
      :color => status.color,
      :is_default => status.is_default,
      :is_final => status.is_final
    }
  end

  def find_status
    @test_execution_status = TestExecutionStatus.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def authorize_manage_settings
    return true if User.current.allowed_to?(:manage_testcase_settings, @project)

    deny_access
  end

  def status_attributes
    params.require(:test_execution_status).permit(:name, :category, :position, :color, :is_default, :is_final).to_h
  end

  # The key is the stable identifier used by queries and API clients; derive it
  # from the name and make it unique per project.
  def derived_key(name)
    base = name.to_s.parameterize(separator: '_').presence || 'status'
    key = base
    suffix = 1
    while TestExecutionStatus.exists?(['key = ? AND project_id = ?', key, @project.id])
      suffix += 1
      key = "#{base}_#{suffix}"
    end
    key
  end
end
