# Project-level catalogue of test environments.
class TestEnvironmentsController < ApplicationController
  include ApplicationsHelper

  before_action :find_project_id
  before_action :authorize_manage_settings
  before_action :find_environment, :only => [:edit, :update, :destroy]

  def index
    @environments = TestEnvironment.where(:project_id => @project.id).ordered.to_a
    @test_environment = TestEnvironment.new(:project_id => @project.id)
  end

  def create
    @test_environment = TestEnvironment.new(:project_id => @project.id)
    @test_environment.safe_attributes = environment_attributes
    if @test_environment.save
      flash[:notice] = l(:notice_successful_create)
      redirect_to project_test_environments_path(@project)
    else
      @environments = TestEnvironment.where(:project_id => @project.id).ordered.to_a
      render :index, :status => :unprocessable_entity
    end
  end

  def edit; end

  def update
    @test_environment.safe_attributes = environment_attributes
    if @test_environment.save
      sync_test_case_environment_names
      flash[:notice] = l(:notice_successful_update)
      redirect_to project_test_environments_path(@project)
    else
      render :edit, :status => :unprocessable_entity
    end
  end

  def destroy
    @test_environment.destroy
    flash[:notice] = l(:notice_successful_delete)
    redirect_to project_test_environments_path(@project)
  end

  private

  def find_environment
    @test_environment = TestEnvironment.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def authorize_manage_settings
    return true if User.current.allowed_to?(:manage_testcase_settings, @project)

    deny_access
  end

  def environment_attributes
    params.require(:test_environment).permit(:name, :description, :position).to_h
  end

  # test_cases.environment is kept as a denormalised copy for exports/queries.
  def sync_test_case_environment_names
    TestCase.where(:test_environment_id => @test_environment.id).
      update_all(:environment => @test_environment.name)
  end
end
