require File.expand_path('../../test_helper', __FILE__)

class TestPlansApiTest < Redmine::ApiTest::Base
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    super
    activate_module_for_projects
  end

  def test_index_requires_authentication
    get '/projects/subproject1/test_plans.json'
    assert_response :unauthorized
  end

  def test_index_returns_plans_of_the_project
    get '/projects/subproject1/test_plans.json', :headers => credentials('admin')
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal TestPlan.where(:project_id => 3).count, json['total_count']
    assert json['test_plans'].all? { |plan| plan['project']['id'] == 3 }
  end

  def test_create_update_and_delete_plan
    assert_difference 'TestPlan.count' do
      post '/projects/subproject1/test_plans.json',
           :params => { :test_plan => { :name => 'API plan', :plan_state => 'ready' } },
           :headers => credentials('admin')
    end
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'API plan', json['name']
    assert_equal 'ready', json['plan_state']

    url = "/projects/subproject1/test_plans/#{json['id']}.json"
    patch url, :params => { :test_plan => { :name => 'Renamed plan' } },
               :headers => credentials('admin')
    assert_response :success
    assert_equal 'Renamed plan', TestPlan.find(json['id']).name

    assert_difference 'TestPlan.count', -1 do
      delete url, :headers => credentials('admin')
    end
    assert_response :no_content
  end

  def test_create_with_invalid_payload_returns_422
    assert_no_difference 'TestPlan.count' do
      post '/projects/subproject1/test_plans.json',
           :params => { :test_plan => { :name => '' } },
           :headers => credentials('admin')
    end
    assert_response :unprocessable_entity
    assert JSON.parse(response.body)['errors'].any?
  end

  def test_update_without_permission_is_rejected
    plan = test_plans(:test_plans_002)
    patch "/projects/subproject1/test_plans/#{plan.id}.json",
          :params => { :test_plan => { :name => 'nope' } },
          :headers => credentials('jsmith')
    assert_response :forbidden
    assert_equal 'Test Plan (1 test case)', plan.reload.name
  end
end
