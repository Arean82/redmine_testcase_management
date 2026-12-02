require File.expand_path('../../test_helper', __FILE__)

class TestExecutionStatusesControllerTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestExecutionStatusesController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003), [:view_project, :view_test_cases, :view_issues,
                                                     :add_test_cases, :edit_test_cases,
                                                     :manage_testcase_settings])
    @project = projects(:projects_003)
  end

  def test_index_lists_system_and_project_statuses
    TestExecutionStatus.create!(:project => @project, :key => 'blocked_by_env', :name => 'Blocked by env',
                                :category => 'blocked', :position => 10)
    get :index, :params => { :project_id => @project.identifier }
    assert_response :success
    assert_select 'table.list td', :text => /Blocked by env/
    assert_select 'table.list td', :text => /Not run/
  end

  def test_create_derives_a_unique_key
    assert_difference 'TestExecutionStatus.count' do
      post :create, :params => { :project_id => @project.identifier,
                                 :test_execution_status => { :name => 'Ready for QA', :category => 'pending' } }
    end
    assert_redirected_to project_test_execution_statuses_path(@project)
    status = TestExecutionStatus.find_by(:project_id => @project.id, :name => 'Ready for QA')
    assert_not_nil status
    assert_equal 'ready_for_qa', status.key
  end

  def test_duplicate_name_gets_a_suffixed_key
    post :create, :params => { :project_id => @project.identifier,
                               :test_execution_status => { :name => 'Ready', :category => 'pending' } }
    post :create, :params => { :project_id => @project.identifier,
                               :test_execution_status => { :name => 'Ready', :category => 'pending' } }
    keys = TestExecutionStatus.where(:project_id => @project.id).pluck(:key).sort
    assert_equal %w[ready ready_2], keys
  end

  def test_update_and_destroy_project_status
    status = TestExecutionStatus.create!(:project => @project, :key => 'custom', :name => 'Custom',
                                         :category => 'pending', :position => 1)
    patch :update, :params => { :project_id => @project.identifier, :id => status.id,
                                :test_execution_status => { :name => 'Custom 2', :color => '#123456' } }
    assert_redirected_to project_test_execution_statuses_path(@project)
    assert_equal 'Custom 2', status.reload.name

    assert_difference 'TestExecutionStatus.count', -1 do
      delete :destroy, :params => { :project_id => @project.identifier, :id => status.id }
    end
  end

  def test_system_status_cannot_be_edited_or_deleted
    system_status = TestExecutionStatus.not_run
    get :edit, :params => { :project_id => @project.identifier, :id => system_status.id }
    assert_response :not_found
    delete :destroy, :params => { :project_id => @project.identifier, :id => system_status.id }
    assert_response :not_found
  end

  def test_status_in_use_cannot_be_deleted
    status = TestExecutionStatus.create!(:project => @project, :key => 'in_use', :name => 'In use',
                                         :category => 'pending', :position => 1)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_columns(:status_id => status.id)

    assert_no_difference 'TestExecutionStatus.count' do
      delete :destroy, :params => { :project_id => @project.identifier, :id => status.id }
    end
    assert_redirected_to project_test_execution_statuses_path(@project)
    assert flash[:error].present?
  end
end
