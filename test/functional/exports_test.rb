require File.expand_path('../../test_helper', __FILE__)

class ExportsTest < Redmine::IntegrationTest
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
    log_user('admin', 'admin')
  end

  def test_test_cases_csv_export
    get '/projects/subproject1/test_cases.csv'
    assert_response :success
    assert_match %r{text/csv}, response.media_type
  end

  def test_test_cases_excel_export
    get '/projects/subproject1/test_cases.xls'
    assert_response :success
    assert_equal 'application/vnd.ms-excel', response.media_type
    assert_match %r{\A<\?xml}, response.body
    assert_includes response.body, 'urn:schemas-microsoft-com:office:spreadsheet'
  end

  def test_test_cases_rtf_export
    get '/projects/subproject1/test_cases.rtf'
    assert_response :success
    assert_equal 'application/rtf', response.media_type
    assert_match %r{\A\{\\rtf1}, response.body
  end

  def test_test_cases_pdf_export
    get '/projects/subproject1/test_cases.pdf'
    assert_response :success
    assert_equal 'application/pdf', response.media_type
    assert_match %r{\A%PDF}, response.body
  end

  def test_test_plans_excel_export_includes_test_cases_column
    get '/projects/subproject1/test_plans.xls'
    assert_response :success
    assert_equal 'application/vnd.ms-excel', response.media_type
    assert_includes response.body, ERB::Util.html_escape(I18n.t(:field_test_cases))
  end

  def test_test_plans_pdf_export
    get '/projects/subproject1/test_plans.pdf'
    assert_response :success
    assert_equal 'application/pdf', response.media_type
    assert_match %r{\A%PDF}, response.body
  end

  def test_test_case_executions_rtf_export
    get '/projects/subproject1/test_case_executions.rtf'
    assert_response :success
    assert_equal 'application/rtf', response.media_type
    assert_match %r{\A\{\\rtf1}, response.body
  end

  def test_test_case_executions_pdf_export
    get '/projects/subproject1/test_case_executions.pdf'
    assert_response :success
    assert_equal 'application/pdf', response.media_type
    assert_match %r{\A%PDF}, response.body
  end
end
