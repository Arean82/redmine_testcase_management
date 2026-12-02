require File.expand_path('../../test_helper', __FILE__)

class TestcaseAuditsTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests TestcaseAuditsController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003),
                           [:view_project, :view_issues, :view_test_cases,
                            :view_test_plans, :view_test_case_executions,
                            :add_test_cases, :edit_test_cases])
    @project = projects(:projects_003)
  end

  def test_update_records_old_and_new_values
    User.current = users(:users_002)
    test_case = test_cases(:test_cases_002)
    test_case.update!(:name => 'Renamed case')

    audit = TestcaseAudit.where(:auditable_type => 'TestCase', :auditable_id => test_case.id).
              order(:id).last
    assert_equal 'update', audit.action
    assert_equal ['Test Case 2 (1 test case execution)', 'Renamed case'], audit.changes_hash['name']
    assert_equal users(:users_002).id, audit.user_id
  end

  def test_create_and_destroy_are_recorded
    test_case = TestCase.create!(:project => @project, :user => users(:users_002),
                                 :name => 'Audited case', :scenario => 'do it')
    create_audit = TestcaseAudit.where(:auditable_type => 'TestCase',
                                       :auditable_id => test_case.id, :action => 'create').first
    assert_not_nil create_audit
    assert_equal [nil, 'Audited case'], create_audit.changes_hash['name']

    assert_difference 'TestcaseAudit.where(action: "destroy").count', 1 do
      test_case.destroy
    end
  end

  def test_unchanged_update_records_nothing
    test_case = test_cases(:test_cases_002)
    test_case.update!(:project_id => @project.id)
    count = TestcaseAudit.where(:auditable_id => test_case.id).count
    test_case.update!(:name => test_case.name)
    assert_equal count, TestcaseAudit.where(:auditable_id => test_case.id).count
  end

  def test_history_page_shows_the_changes
    test_case = test_cases(:test_cases_002)
    test_case.update!(:project_id => @project.id, :name => 'History case')

    get :show, :params => { :project_id => @project.identifier, :type => 'test_case', :id => test_case.id }
    assert_response :success
    assert_select 'table.testcase-audits' do
      assert_select 'li', :text => /Name/
    end
    assert_includes response.body, 'History case'
  end

  def test_history_page_for_plan_and_execution
    plan = test_plans(:test_plans_002)
    plan.update!(:name => 'Plan renamed')

    get :show, :params => { :project_id => @project.identifier, :type => 'test_plan', :id => plan.id }
    assert_response :success
    assert_includes response.body, 'Plan renamed'

    execution = test_case_executions(:test_case_executions_001)
    execution.update!(:comment => 'changed comment')

    get :show, :params => { :project_id => @project.identifier,
                            :type => 'test_case_execution', :id => execution.id }
    assert_response :success
    assert_includes response.body, 'changed comment'
  end

  def test_history_requires_permission
    login_with_permissions(projects(:projects_003), [:view_project, :view_issues])
    get :show, :params => { :project_id => @project.identifier, :type => 'test_case',
                            :id => test_cases(:test_cases_002).id }
    assert_response :forbidden
  end

  def test_unknown_record_returns_404
    get :show, :params => { :project_id => @project.identifier, :type => 'test_case', :id => 999_999 }
    assert_response :not_found
  end
end
