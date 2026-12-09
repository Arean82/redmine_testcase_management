# Project-level catalogue of test environments.
class TestEnvironmentsController < ApplicationController
  accept_api_auth :index, :create, :update, :destroy

  include ApplicationsHelper

  before_action :find_project_id
  before_action :authorize_manage_settings
  before_action :find_environment, :only => [:edit, :update, :destroy]

  def index
    @environments = TestEnvironment.where(:project_id => @project.id).ordered.to_a
    @test_environment = TestEnvironment.new(:project_id => @project.id)

    respond_to do |format|
      format.html
      format.json { render :json => @environments.map { |environment| environment_json(environment) } }
    end
  end

  def create
    @test_environment = TestEnvironment.new(:project_id => @project.id)
    @test_environment.safe_attributes = environment_attributes
    if @test_environment.save
      flash[:notice] = l(:notice_successful_create)
      respond_to do |format|
        format.html { redirect_to project_test_environments_path(@project) }
        format.json { render :json => environment_json(@test_environment), :status => :created }
      end
    else
      @environments = TestEnvironment.where(:project_id => @project.id).ordered.to_a
      respond_to do |format|
        format.html { render :index, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_environment.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def edit; end

  def update
    @test_environment.safe_attributes = environment_attributes
    if @test_environment.save
      sync_test_case_environment_names
      flash[:notice] = l(:notice_successful_update)
      respond_to do |format|
        format.html { redirect_to project_test_environments_path(@project) }
        format.json { render :json => environment_json(@test_environment) }
      end
    else
      respond_to do |format|
        format.html { render :edit, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_environment.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def destroy
    @test_environment.destroy
    flash[:notice] = l(:notice_successful_delete)
    respond_to do |format|
      format.html { redirect_to project_test_environments_path(@project) }
      format.json { head :no_content }
    end
  end

  private

  def environment_json(environment)
    {
      :id => environment.id,
      :project_id => environment.project_id,
      :name => environment.name,
      :description => environment.description,
      :position => environment.position
    }
  end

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
