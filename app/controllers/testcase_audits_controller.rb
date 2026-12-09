# Dedicated change-history view for test cases, test plans and test case
# executions (GET /projects/:project_id/:type/:id/history).
class TestcaseAuditsController < ApplicationController
  accept_api_auth :show

  include ApplicationsHelper

  before_action :find_project_id
  before_action :find_auditable

  def show
    return unless authorize_history!

    @back_url = testcase_auditable_url(@auditable)
    @audits = TestcaseAudit.where(:auditable_type => @auditable.class.name,
                                  :auditable_id => @auditable.id).
               includes(:user).
               recent.
               limit(200).
               to_a
    @title = l(:label_testcase_history)

    respond_to do |format|
      format.html
      format.json do
        render :json => {
          :auditable => {
            :type => @auditable.class.name,
            :id => @auditable.id,
            :label => @auditable_label
          },
          :audits => @audits.map { |audit| audit_json(audit) }
        }
      end
    end
  end

  private

  def audit_json(audit)
    {
      :id => audit.id,
      :action => audit.action,
      :user_id => audit.user_id,
      :user => audit.user&.login,
      :notes => audit.notes,
      :changes => audit.changes_data,
      :created_at => audit.created_at
    }
  end

  def find_auditable
    type = params[:type].to_s
    @auditable =
      case type
      when 'test_case' then TestCase.where(:project_id => @project.id).find(params[:id])
      when 'test_plan' then TestPlan.where(:project_id => @project.id).find(params[:id])
      when 'test_case_execution' then TestCaseExecution.where(:project_id => @project.id).find(params[:id])
      else
        render_404
        return
      end
    @auditable_label = testcase_auditable_label(@auditable)
  rescue ActiveRecord::RecordNotFound
    render_404
  end

  def authorize_history!
    permission = { 'TestCase' => :view_test_cases,
                   'TestPlan' => :view_test_plans,
                   'TestCaseExecution' => :view_test_case_executions }.fetch(@auditable.class.name)

    return true if User.current.allowed_to?(permission, @project)

    deny_access
  end

  def testcase_auditable_url(auditable)
    case auditable
    when TestCase
      project_test_case_path(:project_id => @project, :id => auditable.id)
    when TestPlan
      project_test_plan_path(:project_id => @project, :id => auditable.id)
    when TestCaseExecution
      project_test_case_execution_path(:project_id => @project, :id => auditable.id)
    end
  end

  def testcase_auditable_label(auditable)
    case auditable
    when TestCase then "##{auditable.id} #{auditable.name}"
    when TestPlan then "##{auditable.id} #{auditable.name}"
    when TestCaseExecution then l(:label_test_case_execution) + " ##{auditable.id}"
    else auditable.to_s
    end
  end
end
