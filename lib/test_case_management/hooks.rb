module TestCaseManagement
  # Shows the test case executions that reference the current issue as their
  # defect issue, so test coverage is visible where the bug is discussed.
  class Hooks < Redmine::Hook::ViewListener
    MAX_EXECUTIONS = 50

    def max_executions
      val = Setting.plugin_redmine_testcase_management["issue_executions_limit"].to_i
      val.positive? ? val : MAX_EXECUTIONS
    end

    def view_issues_show_description_bottom(context = {})
      # In development a code reload re-registers this listener, leaving the
      # previous copy active as well. Render at most once per request.
      caller_obj = context[:hook_caller]
      return '' if caller_obj.instance_variable_defined?(:@testcase_management_issue_executions_rendered)

      issue = context[:issue]
      project = issue&.project
      return '' unless project&.module_enabled?(:testcase_management)
      return '' unless User.current.allowed_to?(:view_test_case_executions, project)
      return '' unless tracker_enabled?(issue)

      executions =
        TestCaseExecution.
          where(:defect_issue_id => issue.id, :project_id => project.id).
          includes(:test_case, :status, :executor).
          order(:id).
          limit(max_executions).
          to_a
      return '' if executions.empty?

      caller_obj.instance_variable_set(:@testcase_management_issue_executions_rendered, true)
      caller_obj.render(
        :partial => 'hooks/testcase_management/issue_test_case_executions',
        :locals => { :issue => issue, :executions => executions }
      )
    end

    # When an issue is copied, optionally duplicate the test case executions that
    # referenced the source issue, so the copy carries its own (fresh) QA record.
    # Disabled by default: results belong to the run that produced them.
    def controller_issues_new_after_save(context = {})
      issue = context[:issue]
      params = context[:params] || {}
      return '' if issue.nil? || params[:copy_from].blank?
      return '' unless Setting.plugin_redmine_testcase_management['copy_executions_on_issue_copy'].to_s == '1'

      copy_executions(issue, params[:copy_from].to_i)
      ''
    end

    private

    def copy_executions(issue, source_issue_id)
      project = issue.project
      return if project.nil? || !project.module_enabled?(:testcase_management)
      return unless User.current.allowed_to?(:add_test_case_executions, project)

      source = TestCaseExecution.where(:defect_issue_id => source_issue_id,
                                       :project_id => project.id).to_a
      return if source.empty?

      default_status = TestExecutionStatus.default_statuses.first ||
                       TestExecutionStatus.by_key('not_run').first
      return if default_status.nil?

      TestCaseExecution.transaction do
        source.each do |execution|
          TestCaseExecution.create!(
            :project => project,
            :test_plan_id => execution.test_plan_id,
            :test_case_id => execution.test_case_id,
            :status => default_status,
            :executor_id => User.current.id,
            :execution_date => Time.zone.now,
            :defect_issue_id => issue.id,
            :comment => l(:notice_execution_copied_from_issue, :id => source_issue_id)
          )
        end
      end
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.warn("testcase_management: could not copy executions for issue ##{issue&.id}: #{e.message}")
    end

    # Settings may limit the block to specific trackers ("1,3"); empty = all.
    def tracker_enabled?(issue)
      configured = Setting.plugin_redmine_testcase_management['issue_tab_trackers'].to_s
      ids = configured.split(',').map(&:strip).reject(&:blank?).map(&:to_i)
      ids.empty? || ids.include?(issue.tracker_id)
    end
  end
end
