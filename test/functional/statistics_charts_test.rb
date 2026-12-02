require File.expand_path('../../test_helper', __FILE__)

class StatisticsChartsTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestCasesController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003),
                           [:view_project, :view_issues, :view_test_cases,
                            :view_test_plans, :view_test_case_executions])
  end

  def test_test_case_statistics_render_a_status_bar
    get :statistics, :params => { :project_id => projects(:projects_003).identifier }
    assert_response :success
    assert_select 'div.testcase-status-bar', :minimum => 1
    assert_select 'td.progress_chart', :minimum => 1
  end
end

class TestPlanStatisticsChartsTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestPlansController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003),
                           [:view_project, :view_issues, :view_test_cases,
                            :view_test_plans, :view_test_case_executions])
  end

  def test_test_plan_statistics_render_a_status_bar
    get :statistics, :params => { :project_id => projects(:projects_003).identifier }
    assert_response :success
    assert_select 'div.testcase-status-bar', :minimum => 1
    assert_select 'td.progress_chart', :minimum => 1
  end
end
