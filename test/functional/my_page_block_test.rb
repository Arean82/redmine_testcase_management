require File.expand_path('../../test_helper', __FILE__)

class MyPageBlockTest < ActionController::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  tests MyController

  def setup
    activate_module_for_projects
    login_with_permissions(projects(:projects_003),
                           [:view_project, :view_issues, :view_test_cases,
                            :view_test_plans, :view_test_case_executions])
    @user = User.find(@request.session[:user_id])
    @user.pref.my_page_layout = { 'left' => ['testcase_assigned_to_me'],
                                  'right' => [], 'top' => [] }
    @user.pref.save!
    @test_case = test_cases(:test_cases_002)
    @test_case.update_columns(:project_id => projects(:projects_003).id, :user_id => @user.id)
  end

  def test_my_page_renders_the_test_cases_block
    get :page
    assert_response :success
    assert_select 'div#block-testcase_assigned_to_me', 1
    assert_includes response.body, @test_case.name
  end

  def test_block_only_lists_the_current_users_test_cases
    other_case = test_cases(:test_cases_003)
    other_case.update_columns(:project_id => projects(:projects_003).id, :user_id => users(:users_002).id)

    get :page
    assert_response :success
    assert_includes response.body, @test_case.name
    assert_not_include response.body, other_case.name
  end
end
