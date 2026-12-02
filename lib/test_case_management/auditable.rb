module TestCaseManagement
  # Records a compact, human readable change history for the plugin's records.
  # Redmine's own journals table is issue-centric, so the plugin keeps its own
  # +testcase_audits+ table and a dedicated history view.
  module Auditable
    # Attributes that are worth showing in the history. Timestamps, derived
    # copies (like test_cases.environment) and internal columns are skipped.
    AUDITED_ATTRIBUTES = {
      'TestCase' => %w[name scenario expected environment case_state priority subsystem
                       preconditions user_id test_environment_id test_suite_id archived_at],
      'TestPlan' => %w[name plan_state notes user_id begin_date end_date estimated_bug source_plan_id],
      'TestCaseExecution' => %w[status_id executor_id comment execution_date defect_issue_id
                                test_plan_id test_case_id automation_source external_run_id
                                build_url duration_seconds]
    }.freeze

    def self.included(base)
      base.has_many :testcase_audits, :as => :auditable, :dependent => :delete_all
      base.after_create { testcase_management_record_audit('create') }
      base.after_update { testcase_management_record_audit('update') }
      base.after_destroy { testcase_management_record_audit('destroy') }
    end

    # Attribute names tracked for this record type.
    def testcase_audited_attributes
      AUDITED_ATTRIBUTES[self.class.name] || []
    end

    def testcase_management_record_audit(action)
      changes = testcase_management_audited_changes(action)
      return if action == 'update' && changes.empty?

      TestcaseAudit.create!(
        :project_id => project_id,
        :auditable_type => self.class.name,
        :auditable_id => id,
        :user_id => testcase_management_audit_user_id,
        :action => action,
        :changes_data => changes,
        :created_at => Time.zone.now
      )
    rescue ActiveRecord::ActiveRecordError => e
      # History must never break a save; log with plugin context instead.
      Rails.logger.warn("testcase_management: could not record audit for #{self.class.name}##{id}: #{e.message}")
    end

    private

    def testcase_management_audited_changes(action)
      attributes = testcase_audited_attributes
      return {} if attributes.empty?

      case action
      when 'create'
        attributes.index_with { |attribute| [nil, public_send(attribute)] }.
          reject { |_attribute, (_old, new_value)| new_value.nil? }
      when 'update'
        saved_changes.slice(*attributes)
      else
        {}
      end
    end

    def testcase_management_audit_user_id
      User.current&.logged? ? User.current.id : nil
    end
  end
end
