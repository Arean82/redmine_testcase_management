require File.expand_path("../../test_helper", __FILE__)

class GlobalSearchTest < ActiveSupport::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    activate_module_for_projects
    @project = projects(:projects_003)
    @test_case = test_cases(:test_cases_002)
    @test_case.update_columns(:project_id => @project.id,
                              :name => 'Checkout flow works',
                              :scenario => 'Open the cart and pay',
                              :updated_at => Time.zone.now)
  end

  def test_search_providers_are_registered
    assert_includes Redmine::Search.available_search_types, 'test_cases'
    assert_includes Redmine::Search.available_search_types, 'test_plans'
  end

  def test_finds_test_cases_by_name_and_scenario
    user = users(:users_001)
    assert_includes ids_for(TestCase, 'Checkout flow', user), @test_case.id
    assert_includes ids_for(TestCase, 'Open the cart', user), @test_case.id
    assert_empty ids_for(TestCase, 'no such token', user)
  end

  def test_titles_only_searches_only_the_first_column
    user = users(:users_001)
    assert_includes ids_for(TestCase, 'Checkout flow', user, :titles_only => true), @test_case.id
    assert_empty ids_for(TestCase, 'Open the cart', user, :titles_only => true)
  end

  def test_results_respect_project_permissions
    plan = test_plans(:test_plans_002)
    plan.update_columns(:name => 'Release smoke plan')

    allowed = users(:users_001)
    assert_includes ids_for(TestPlan, 'Release smoke', allowed), plan.id

    # A user without the plugin permission on this project sees nothing.
    outsider = User.generate!(:login => "search_outsider_#{User.count}", :password => 'secret1234')
    User.add_to_project(outsider, projects(:projects_001), roles(:roles_001))
    assert_empty ids_for(TestPlan, 'Release smoke', outsider)
    assert_empty ids_for(TestCase, 'Checkout flow', outsider)
  end

  def test_search_results_render_through_acts_as_event
    user = users(:users_001)
    User.current = user
    results = TestCase.search_results('Checkout flow', user, @project)
    assert_equal [@test_case.id], results.map(&:id)

    test_case = results.first
    assert_includes test_case.event_title, 'Checkout flow works'
    assert_equal({ :controller => 'test_cases', :action => 'show',
                   :project_id => @project.id, :id => @test_case.id },
                 test_case.event_url)
    assert_equal 'test-case', test_case.event_type
  end

  def test_type_labels_exist
    assert_equal 'Test cases', I18n.t('label_test_case_plural')
    assert_equal 'Test plans', I18n.t('label_test_plan_plural')
  end

  private

  def ids_for(klass, question, user, options = {})
    klass.search_result_ranks_and_ids(question, user, @project, options).map(&:last)
  end
end
