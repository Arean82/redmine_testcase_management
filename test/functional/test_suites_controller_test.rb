require File.expand_path('../../test_helper', __FILE__)

class TestSuitesControllerTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestSuitesController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003), [:view_project, :view_test_cases, :view_issues,
                                                     :add_test_cases, :edit_test_cases,
                                                     :manage_testcase_settings])
    @project = projects(:projects_003)
  end

  def test_create_root_and_child_suite
    assert_difference 'TestSuite.count', 2 do
      post :create, :params => { :project_id => @project.identifier,
                                 :test_suite => { :name => 'Smoke' } }
      assert_redirected_to project_test_suites_path(@project)
      parent = TestSuite.find_by(:project_id => @project.id, :name => 'Smoke')
      post :create, :params => { :project_id => @project.identifier,
                                 :test_suite => { :name => 'Login', :parent_id => parent.id } }
    end
    child = TestSuite.find_by(:project_id => @project.id, :name => 'Login')
    assert_equal 'Smoke / Login', child.to_s
  end

  def test_duplicate_name_is_rejected
    TestSuite.create!(:project => @project, :name => 'Smoke')
    assert_no_difference 'TestSuite.count' do
      post :create, :params => { :project_id => @project.identifier,
                                 :test_suite => { :name => 'smoke' } }
    end
    assert_response :unprocessable_entity
  end

  def test_parent_from_another_project_is_rejected
    other = TestSuite.create!(:project => projects(:projects_001), :name => 'Foreign')
    suite = TestSuite.new(:project => @project, :name => 'Local', :parent_id => other.id)
    assert_not suite.valid?
    assert_includes suite.errors[:parent], 'is invalid'
  end

  def test_update_and_destroy
    suite = TestSuite.create!(:project => @project, :name => 'Smoke')
    patch :update, :params => { :project_id => @project.identifier, :id => suite.id,
                                :test_suite => { :name => 'Smoke tests' } }
    assert_redirected_to project_test_suites_path(@project)
    assert_equal 'Smoke tests', suite.reload.name

    assert_difference 'TestSuite.count', -1 do
      delete :destroy, :params => { :project_id => @project.identifier, :id => suite.id }
    end
  end

  def test_edit_form_excludes_self_and_descendants
    parent = TestSuite.create!(:project => @project, :name => 'Parent')
    child = TestSuite.create!(:project => @project, :name => 'Child', :parent => parent)
    get :edit, :params => { :project_id => @project.identifier, :id => parent.id }
    assert_response :success
    assert_not_select "select#test_suite_parent_id option[value='#{parent.id}']"
    assert_not_select "select#test_suite_parent_id option[value='#{child.id}']"
  end
end
