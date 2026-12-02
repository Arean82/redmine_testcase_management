require File.expand_path('../../test_helper', __FILE__)

class TestCasesApiTest < Redmine::ApiTest::Base
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions

  def setup
    super
    activate_module_for_projects
  end

  def test_index_requires_authentication
    get '/projects/subproject1/test_cases.json'
    assert_response :unauthorized
  end

  def test_index_returns_test_cases_of_the_project
    get '/projects/subproject1/test_cases.json', :headers => credentials('admin')
    assert_response :success
    json = JSON.parse(response.body)
    assert_kind_of Array, json['test_cases']
    assert_equal TestCase.where(:project_id => 3).count, json['total_count']
    assert json['test_cases'].all? { |c| c['project']['id'] == 3 }
    assert json['test_cases'].first.key?('steps')
  end

  def test_create_test_case_with_steps
    assert_difference 'TestCase.count' do
      post '/projects/subproject1/test_cases.json',
           :params => {
             :test_case => {
               :name => 'API case',
               :scenario => 'do something',
               :expected => 'it works',
               :environment => 'CI',
               :test_case_steps_attributes => [
                 { :action => 'click', :expected_result => 'clicked' }
               ]
             }
           },
           :headers => credentials('admin')
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'API case', json['name']
    assert_equal 1, json['steps'].size
    assert_equal 'click', json['steps'].first['action']
  end

  def test_create_with_invalid_payload_returns_422
    assert_no_difference 'TestCase.count' do
      post '/projects/subproject1/test_cases.json',
           :params => { :test_case => { :name => '' } },
           :headers => credentials('admin')
    end
    assert_response :unprocessable_entity
    assert JSON.parse(response.body)['errors'].any?
  end

  def test_show_update_and_delete
    test_case = test_cases(:test_cases_001)
    url = "/projects/subproject1/test_cases/#{test_case.id}.json"

    get url, :headers => credentials('admin')
    assert_response :success
    assert_equal test_case.name, JSON.parse(response.body)['name']

    patch url, :params => { :test_case => { :name => 'Renamed via API' } },
               :headers => credentials('admin')
    assert_response :success
    assert_equal 'Renamed via API', test_case.reload.name

    assert_difference 'TestCase.count', -1 do
      delete url, :headers => credentials('admin')
    end
    assert_response :no_content
  end

  def test_update_without_permission_is_rejected
    test_case = test_cases(:test_cases_001)
    patch "/projects/subproject1/test_cases/#{test_case.id}.json",
          :params => { :test_case => { :name => 'nope' } },
          :headers => credentials('jsmith')
    assert_response :forbidden
    assert_equal test_case.name, test_case.reload.name
  end
end
