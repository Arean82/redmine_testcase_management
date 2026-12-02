require File.expand_path('../../test_helper', __FILE__)

class TestCaseExecutionsApiTest < Redmine::ApiTest::Base
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
  end

  def test_index_requires_authentication
    get '/projects/subproject1/test_case_executions.json'
    assert_response :unauthorized
  end

  def test_index_returns_executions_of_the_project
    get '/projects/subproject1/test_case_executions.json', :headers => credentials('admin')
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal TestCaseExecution.where(:project_id => 3).count, json['total_count']
    assert json['test_case_executions'].all? { |execution| execution['project']['id'] == 3 }
    assert json['test_case_executions'].first.key?('status')
  end

  def test_create_update_and_delete_execution
    assert_difference 'TestCaseExecution.count' do
      post '/projects/subproject1/test_case_executions.json',
           :params => {
             :test_case_execution => {
               :test_plan_id => 3,
               :test_case_id => 3,
               :status_id => 3,
               :execution_date => '2024-05-01',
               :comment => 'run from API'
             }
           },
           :headers => credentials('admin')
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'run from API', json['comment']
    assert_equal 3, json['status']['id']

    url = "/projects/subproject1/test_case_executions/#{json['id']}.json"
    patch url, :params => { :test_case_execution => { :status_id => 4 } },
               :headers => credentials('admin')
    assert_response :success
    assert_equal 4, TestCaseExecution.find(json['id']).status_id

    assert_difference 'TestCaseExecution.count', -1 do
      delete url, :headers => credentials('admin')
    end
    assert_response :no_content
  end

  def test_create_without_required_fields_returns_422
    assert_no_difference 'TestCaseExecution.count' do
      post '/projects/subproject1/test_case_executions.json',
           :params => { :test_case_execution => { :comment => 'incomplete' } },
           :headers => credentials('admin')
    end
    assert_response :unprocessable_entity
    assert JSON.parse(response.body)['errors'].any?
  end

  def test_show_returns_not_found_for_other_project
    get '/projects/subproject1/test_case_executions.json', :headers => credentials('admin')
    foreign_id = JSON.parse(response.body)['test_case_executions'].map { |e| e['id'] }.max
    get "/projects/subproject1/test_case_executions/#{foreign_id + 1000}.json",
        :headers => credentials('admin')
    assert_response :not_found
  end

  def test_create_with_ci_metadata
    assert_difference 'TestCaseExecution.count' do
      post '/projects/subproject1/test_case_executions.json',
           :params => {
             :test_case_execution => {
               :test_plan_id => 3,
               :test_case_id => 3,
               :status_id => 5,
               :execution_date => '2024-05-01',
               :automation_source => 'jenkins',
               :external_run_id => 'build-42',
               :build_url => 'https://ci.example.com/job/42',
               :duration_seconds => 12
             }
           },
           :headers => credentials('admin')
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'jenkins', json['automation_source']
    assert_equal 'build-42', json['external_run_id']
    assert_equal 'https://ci.example.com/job/42', json['build_url']
    assert_equal 12, json['duration_seconds']
  end
end
