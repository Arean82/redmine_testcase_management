require File.expand_path("../../test_helper", __FILE__)

class TestCaseCataloguesTest < ActiveSupport::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  def setup
    @project = projects(:projects_003)
    @user = users(:users_002)
  end

  def test_environment_name_is_mirrored_into_the_legacy_column
    environment = TestEnvironment.create!(:project => @project, :name => 'Staging')
    test_case = TestCase.create!(:project => @project, :user => @user, :name => 'Case',
                                 :scenario => 'do it', :test_environment => environment)
    assert_equal 'Staging', test_case.environment

    environment.update!(:name => 'Staging 2')
    TestCase.find(test_case.id).update!(:name => 'Case renamed')
    assert_equal 'Staging 2', TestCase.find(test_case.id).environment
  end

  def test_environment_name_must_be_unique_per_project
    TestEnvironment.create!(:project => @project, :name => 'QA')
    duplicate = TestEnvironment.new(:project => @project, :name => 'qa')
    assert_not duplicate.valid?
    assert duplicate.errors[:name].any?

    other_project = TestEnvironment.new(:project => projects(:projects_001), :name => 'QA')
    assert other_project.valid?
  end

  def test_suite_path_and_descendants
    parent = TestSuite.create!(:project => @project, :name => 'Parent')
    child = TestSuite.create!(:project => @project, :name => 'Child', :parent => parent)
    grandchild = TestSuite.create!(:project => @project, :name => 'Grandchild', :parent => child)

    assert_equal 'Parent / Child / Grandchild', grandchild.to_s
    assert_equal [child, parent], grandchild.ancestors
  end

  def test_suite_cannot_be_parented_to_its_descendant
    parent = TestSuite.create!(:project => @project, :name => 'Parent')
    child = TestSuite.create!(:project => @project, :name => 'Child', :parent => parent)

    parent.parent_id = child.id
    assert_not parent.valid?
  end

  def test_position_is_assigned_automatically
    first = TestEnvironment.create!(:project => @project, :name => 'One')
    second = TestEnvironment.create!(:project => @project, :name => 'Two')
    assert_equal 1, first.position
    assert_equal 2, second.position
  end
end
