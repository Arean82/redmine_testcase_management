# Project-level catalogue of test suites (optionally nested one level deep).
class TestSuitesController < ApplicationController
  accept_api_auth :index, :create, :update, :destroy

  include ApplicationsHelper

  before_action :find_project_id
  before_action :authorize_manage_settings
  before_action :find_suite, :only => [:edit, :update, :destroy]

  def index
    @suites = TestSuite.where(:project_id => @project.id).ordered.to_a
    @test_suite = TestSuite.new(:project_id => @project.id)

    respond_to do |format|
      format.html
      format.json { render :json => @suites.map { |suite| suite_json(suite) } }
    end
  end

  def create
    @test_suite = TestSuite.new(:project_id => @project.id)
    @test_suite.safe_attributes = suite_attributes
    if @test_suite.save
      flash[:notice] = l(:notice_successful_create)
      respond_to do |format|
        format.html { redirect_to project_test_suites_path(@project) }
        format.json { render :json => suite_json(@test_suite), :status => :created }
      end
    else
      @suites = TestSuite.where(:project_id => @project.id).ordered.to_a
      respond_to do |format|
        format.html { render :index, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_suite.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def edit; end

  def update
    @test_suite.safe_attributes = suite_attributes
    if @test_suite.save
      flash[:notice] = l(:notice_successful_update)
      respond_to do |format|
        format.html { redirect_to project_test_suites_path(@project) }
        format.json { render :json => suite_json(@test_suite) }
      end
    else
      respond_to do |format|
        format.html { render :edit, :status => :unprocessable_entity }
        format.json { render :json => { :errors => @test_suite.errors.full_messages }, :status => :unprocessable_entity }
      end
    end
  end

  def destroy
    @test_suite.destroy
    flash[:notice] = l(:notice_successful_delete)
    respond_to do |format|
      format.html { redirect_to project_test_suites_path(@project) }
      format.json { head :no_content }
    end
  end

  private

  def suite_json(suite)
    {
      :id => suite.id,
      :project_id => suite.project_id,
      :parent_id => suite.parent_id,
      :name => suite.name,
      :description => suite.description,
      :position => suite.position
    }
  end

  def find_suite
    @test_suite = TestSuite.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def authorize_manage_settings
    return true if User.current.allowed_to?(:manage_testcase_settings, @project)

    deny_access
  end

  def suite_attributes
    attributes = params.require(:test_suite).permit(:name, :description, :position, :parent_id).to_h
    attributes[:parent_id] = nil if attributes[:parent_id].blank?
    attributes
  end
end
