# JSON API for test plans.
#
#   GET    /projects/:project_id/test_plans.json
#   POST   /projects/:project_id/test_plans.json
#   GET    /projects/:project_id/test_plans/:id.json
#   PATCH  /projects/:project_id/test_plans/:id.json
#   DELETE /projects/:project_id/test_plans/:id.json
class TestPlansApiController < ApplicationController
  accept_api_auth :index, :show, :create, :update, :destroy

  before_action :find_project_by_project_id
  before_action :find_test_plan, :only => [:show, :update, :destroy]

  def index
    return unless authorize_test_plans!(:view_test_plans)

    limit = params.fetch(:limit, 100).to_i.clamp(1, 500)
    offset = params.fetch(:offset, 0).to_i.clamp(0, 1_000_000)

    scope = TestPlan.where(:project_id => @project.id).order(:id)
    total = scope.count
    plans = scope.offset(offset).limit(limit).to_a

    render :json => {
      :test_plans => plans.map { |plan| serialize(plan) },
      :total_count => total,
      :offset => offset,
      :limit => limit
    }
  end

  def show
    return unless authorize_test_plans!(:view_test_plans)

    render :json => serialize(@test_plan)
  end

  def create
    return unless authorize_test_plans!(:add_test_plans)

    @test_plan = TestPlan.new(plan_attributes)
    @test_plan.project = @project
    @test_plan.user ||= User.current

    if @test_plan.save
      render :json => serialize(@test_plan), :status => :created,
             :location => project_test_plan_path(@project, @test_plan, :format => 'json')
    else
      render_validation_errors(@test_plan)
    end
  end

  def update
    return unless authorize_test_plans!(:edit_test_plans)

    if @test_plan.update(plan_attributes)
      render :json => serialize(@test_plan)
    else
      render_validation_errors(@test_plan)
    end
  end

  def destroy
    return unless authorize_test_plans!(:delete_test_plans)

    if @test_plan.destroy
      head :no_content
    else
      render :json => { :errors => @test_plan.errors.full_messages }, :status => :unprocessable_entity
    end
  end

  private

  def find_test_plan
    @test_plan = TestPlan.where(:project_id => @project.id).find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render :json => { :errors => [l(:error_test_plan_not_found)] }, :status => :not_found
  end

  def authorize_test_plans!(permission)
    unless User.current.logged?
      render :json => { :errors => [l(:notice_not_authorized)] }, :status => :unauthorized
      return false
    end
    return true if User.current.allowed_to?(permission, @project)

    render :json => { :errors => [l(:notice_not_authorized)] }, :status => :forbidden
    false
  end

  def plan_attributes
    params.fetch(:test_plan, {}).permit(
      :name, :plan_state, :notes, :user_id, :begin_date, :end_date, :estimated_bug
    ).to_h
  end

  def serialize(plan)
    {
      :id => plan.id,
      :project => { :id => plan.project_id, :name => plan.project&.name },
      :name => plan.name,
      :plan_state => plan.plan_state,
      :notes => plan.notes,
      :user => { :id => plan.user_id, :name => plan.user&.name },
      :begin_date => plan.begin_date,
      :end_date => plan.end_date,
      :estimated_bug => plan.estimated_bug,
      :test_case_count => plan.test_plan_cases.count
    }
  end
end
