class TestcaseAudit < ApplicationRecord
  ACTIONS = %w[create update destroy].freeze

  belongs_to :project
  belongs_to :user, optional: true
  belongs_to :auditable, polymorphic: true, optional: true

  validates :auditable_type, :auditable_id, :action, presence: true
  validates :action, inclusion: { in: ACTIONS }

  serialize :changes_data, coder: JSON

  scope :recent, -> { order(:created_at => :desc, :id => :desc) }

  def changes_hash
    changes_data.is_a?(Hash) ? changes_data : {}
  end

  # Human readable action name, localised in the plugin locale files.
  def action_label
    I18n.t("label_testcase_audit_#{action}", :default => action.humanize)
  end

  # Localised attribute label (shared plugin locale keys).
  def attribute_label(attribute)
    I18n.t("field_#{attribute}", :default => attribute.to_s.humanize)
  end

  # Renders a stored change value, resolving ids to their display names.
  def display_value(attribute, value)
    return I18n.t(:label_none) if value.nil? || value.to_s.empty?

    display =
      case attribute.to_s
      when 'user_id', 'executor_id' then User.find_by(:id => value)&.name
      when 'status_id' then TestExecutionStatus.find_by(:id => value)&.name
      when 'test_environment_id' then TestEnvironment.find_by(:id => value)&.name
      when 'test_suite_id' then TestSuite.find_by(:id => value)&.name
      when 'test_plan_id', 'test_case_id', 'source_plan_id', 'defect_issue_id' then "##{value}"
      end
    display.presence || value.to_s
  end
end
