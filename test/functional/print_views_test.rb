require File.expand_path('../../test_helper', __FILE__)

class PrintViewsTest < Redmine::IntegrationTest
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
  end

  def test_test_case_print_view_is_standalone
    log_user('admin', 'admin')
    test_case = test_cases(:test_cases_001)
    get "/projects/subproject1/test_cases/#{test_case.id}/print"
    assert_response :success
    assert_includes response.body, test_case.name
    assert_match %r{\A<!DOCTYPE html>}, response.body
    assert_not_include response.body, 'id="top-menu"'
  end

  def test_test_plan_print_view_lists_its_test_cases
    log_user('admin', 'admin')
    test_plan = test_plans(:test_plans_002)
    get "/projects/subproject1/test_plans/#{test_plan.id}/print"
    assert_response :success
    assert_includes response.body, test_plan.name
    assert_match %r{\A<!DOCTYPE html>}, response.body
  end

  def test_print_requires_authentication
    get "/projects/subproject1/test_cases/#{test_cases(:test_cases_001).id}/print"
    assert_response :redirect
    assert_match %r{/login}, response.location.to_s
  end
end
