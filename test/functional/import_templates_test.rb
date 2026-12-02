require File.expand_path('../../test_helper', __FILE__)

class ImportTemplatesTest < Redmine::IntegrationTest
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
  end

  def test_test_case_template_contains_mappable_headers
    log_user('admin', 'admin')
    get '/projects/subproject1/test_cases/import_template'
    assert_response :success
    assert_match %r{text/csv}, response.media_type
    assert_includes response.body, TestCaseImport::AUTO_MAPPABLE_FIELDS.values.map { |key| I18n.t(key) }.join(',')
  end

  def test_test_plan_template_contains_mappable_headers
    log_user('admin', 'admin')
    get '/projects/subproject1/test_plans/import_template'
    assert_response :success
    assert_includes response.body, I18n.t(:field_test_plan)
  end

  def test_execution_template_contains_mappable_headers
    log_user('admin', 'admin')
    get '/projects/subproject1/test_case_executions/import_template'
    assert_response :success
    assert_includes response.body, I18n.t(:field_execution_date)
  end

  def test_template_requires_the_add_permission
    log_user('jsmith', 'jsmith')
    get '/projects/subproject1/test_cases/import_template'
    assert_response :forbidden
  end
end
