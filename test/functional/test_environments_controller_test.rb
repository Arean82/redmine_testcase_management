require File.expand_path('../../test_helper', __FILE__)

class TestCatalogueSettingsTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestEnvironmentsController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003), [:view_project, :view_test_cases, :view_issues,
                                                     :add_test_cases, :edit_test_cases,
                                                     :manage_testcase_settings])
    @project = projects(:projects_003)
  end

  def test_index_lists_environments
    TestEnvironment.create!(:project => @project, :name => 'Staging')
    get :index, :params => { :project_id => @project.identifier }
    assert_response :success
    assert_select 'table.list td', :text => 'Staging'
  end

  def test_create_environment
    assert_difference 'TestEnvironment.count' do
      post :create, :params => { :project_id => @project.identifier,
                                 :test_environment => { :name => 'Production', :description => 'live' } }
    end
    assert_redirected_to project_test_environments_path(@project)
    environment = TestEnvironment.find_by(:project_id => @project.id, :name => 'Production')
    assert_not_nil environment
    assert_equal 'live', environment.description
  end

  def test_create_without_name_rerenders_index
    assert_no_difference 'TestEnvironment.count' do
      post :create, :params => { :project_id => @project.identifier,
                                 :test_environment => { :name => '' } }
    end
    assert_response :unprocessable_entity
  end

  def test_update_environment_syncs_test_case_environment_string
    environment = TestEnvironment.create!(:project => @project, :name => 'QA')
    test_case = test_cases(:test_cases_002)
    test_case.update!(project: @project) if test_case.project_id != @project.id
    test_case.update_columns(:test_environment_id => environment.id, :environment => 'QA')

    patch :update, :params => { :project_id => @project.identifier, :id => environment.id,
                                :test_environment => { :name => 'QA2' } }
    assert_redirected_to project_test_environments_path(@project)
    assert_equal 'QA2', environment.reload.name
    assert_equal 'QA2', test_case.reload.environment
  end

  def test_destroy_environment
    environment = TestEnvironment.create!(:project => @project, :name => 'Temp')
    assert_difference 'TestEnvironment.count', -1 do
      delete :destroy, :params => { :project_id => @project.identifier, :id => environment.id }
    end
    assert_redirected_to project_test_environments_path(@project)
  end

  def test_requires_manage_permission
    login_with_permissions(projects(:projects_003), [:view_project, :view_test_cases, :view_issues])
    get :index, :params => { :project_id => @project.identifier }
    assert_response :forbidden
  end
end
