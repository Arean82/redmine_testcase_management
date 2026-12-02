require File.expand_path("../../test_helper", __FILE__)

class TestCaseManagementHooksTest < ActiveSupport::TestCase
  fixtures :projects, :users, :roles, :members, :member_roles, :enabled_modules,
           :issues, :issue_statuses, :trackers, :projects_trackers,
           :test_plans, :test_cases, :test_case_executions, :test_plan_cases,
           :test_execution_statuses

  # Stands in for the controller/view that called the hook.
  class HookCaller
    attr_reader :rendered

    def render(options)
      @rendered = options
      'rendered'
    end
  end

  setup do
    activate_module_for_projects
    User.current = users(:users_001)
  end

  def test_renders_executions_that_reference_the_issue
    issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, issue.id)

    caller_obj = HookCaller.new
    result = TestCaseManagement::Hooks.instance.view_issues_show_description_bottom(
      :issue => issue, :hook_caller => caller_obj
    )

    assert_equal 'rendered', result
    assert_equal [execution.id], caller_obj.rendered[:locals][:executions].map(&:id)
    assert_equal 'hooks/testcase_management/issue_test_case_executions', caller_obj.rendered[:partial]
  end

  def test_renders_nothing_without_matching_executions
    issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, nil)

    caller_obj = HookCaller.new
    result = TestCaseManagement::Hooks.instance.view_issues_show_description_bottom(
      :issue => issue, :hook_caller => caller_obj
    )

    assert_equal '', result
    assert_nil caller_obj.rendered
  end

  def test_renders_nothing_when_the_project_module_is_disabled
    issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, issue.id)
    EnabledModule.where(:project_id => issue.project_id,
                        :name => 'testcase_management').delete_all

    caller_obj = HookCaller.new
    result = TestCaseManagement::Hooks.instance.view_issues_show_description_bottom(
      :issue => issue, :hook_caller => caller_obj
    )

    assert_equal '', result
  end

  def test_respects_the_tracker_setting
    issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, issue.id)

    with_plugin_settings('issue_tab_trackers' => (issue.tracker_id + 1).to_s) do
      caller_obj = HookCaller.new
      result = TestCaseManagement::Hooks.instance.view_issues_show_description_bottom(
        :issue => issue, :hook_caller => caller_obj
      )
      assert_equal '', result
      assert_nil caller_obj.rendered
    end

    with_plugin_settings('issue_tab_trackers' => issue.tracker_id.to_s) do
      caller_obj = HookCaller.new
      assert_equal 'rendered',
                   TestCaseManagement::Hooks.instance.view_issues_show_description_bottom(
                     :issue => issue, :hook_caller => caller_obj
                   )
    end
  end

  def test_copy_issue_duplicates_linked_executions_when_enabled
    source_issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, source_issue.id)

    target = Issue.generate!(:project_id => source_issue.project_id,
                             :tracker_id => source_issue.tracker_id,
                             :subject => 'Copy of the bug', :author_id => 1)
    # Creating an issue resets User.current in the test environment.
    User.current = users(:users_001)

    with_plugin_settings('copy_executions_on_issue_copy' => '0') do
      assert_no_difference 'TestCaseExecution.count' do
        TestCaseManagement::Hooks.instance.controller_issues_new_after_save(
          :issue => target, :params => { :copy_from => source_issue.id }
        )
      end
    end

    with_plugin_settings('copy_executions_on_issue_copy' => '1') do
      assert_difference 'TestCaseExecution.count', 1 do
        TestCaseManagement::Hooks.instance.controller_issues_new_after_save(
          :issue => target, :params => { :copy_from => source_issue.id }
        )
      end
    end

    copied = TestCaseExecution.order(:id).last
    assert_equal target.id, copied.defect_issue_id
    assert_equal execution.test_case_id, copied.test_case_id
    assert_equal 'not_run', copied.status.key
  end

  def test_copy_issue_does_nothing_without_copy_from
    target = issues(:issues_013)
    with_plugin_settings('copy_executions_on_issue_copy' => '1') do
      assert_no_difference 'TestCaseExecution.count' do
        TestCaseManagement::Hooks.instance.controller_issues_new_after_save(
          :issue => target, :params => {}
        )
      end
    end
  end

  def test_renders_only_once_per_request
    issue = issues(:issues_013)
    execution = test_case_executions(:test_case_executions_001)
    execution.update_column(:defect_issue_id, issue.id)

    caller_obj = HookCaller.new
    hook = TestCaseManagement::Hooks.instance
    assert_equal 'rendered', hook.view_issues_show_description_bottom(:issue => issue, :hook_caller => caller_obj)
    assert_equal '', hook.view_issues_show_description_bottom(:issue => issue, :hook_caller => caller_obj)
  end
end
