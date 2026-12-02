# Project-level catalogue of execution statuses. The six system statuses
# (project_id IS NULL) are seeded and shown read-only; projects can add, edit
# and delete their own statuses.
class TestExecutionStatusesController < ApplicationController
  include ApplicationsHelper

  before_action :find_project_id
  before_action :authorize_manage_settings
  before_action :find_status, :only => [:edit, :update, :destroy]

  def index
    @statuses = TestExecutionStatus.system.ordered.to_a +
                TestExecutionStatus.where(:project_id => @project.id).ordered.to_a
    @test_execution_status = TestExecutionStatus.new(:project_id => @project.id)
  end

  def create
    @test_execution_status = TestExecutionStatus.new(:project_id => @project.id)
    @test_execution_status.safe_attributes = status_attributes
    @test_execution_status.key = derived_key(@test_execution_status.name)
    @test_execution_status.category ||= 'pending'

    if @test_execution_status.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to project_test_execution_statuses_path(@project)
    else
      @statuses = TestExecutionStatus.system.ordered.to_a +
                  TestExecutionStatus.where(:project_id => @project.id).ordered.to_a
      render :index, :status => :unprocessable_entity
    end
  end

  def edit; end

  def update
    @test_execution_status.safe_attributes = status_attributes
    if @test_execution_status.save
      flash[:notice] = l(:notice_successful_update)
      redirect_to project_test_execution_statuses_path(@project)
    else
      render :edit, :status => :unprocessable_entity
    end
  end

  def destroy
    if @test_execution_status.destroy
      flash[:notice] = l(:notice_successful_delete)
    else
      # Statuses that are still referenced by executions must not disappear.
      flash[:error] = @test_execution_status.errors.full_messages.join(', ').presence ||
                      l(:error_delete_failure)
    end
    redirect_to project_test_execution_statuses_path(@project)
  end

  private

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
