class CreateTestPlans < ActiveRecord::Migration[5.2]
  # Permissions introduced by this plugin. A full rollback
  # (bin/rails redmine:plugins:migrate NAME=redmine_testcase_management VERSION=0)
  # runs this method last, so plugin data that is not tied to the plugin tables
  # is purged here as well and no traces are left behind.
  PLUGIN_PERMISSIONS = %i[
    view_test_cases add_test_cases edit_test_cases delete_test_cases
    view_test_plans add_test_plans edit_test_plans delete_test_plans
    view_test_case_executions add_test_case_executions
    edit_test_case_executions delete_test_case_executions
  ].freeze

  def up
    create_table :test_plans do |t|
      t.string :name
      t.datetime :begin_date
      t.datetime :end_date
      t.integer :estimated_bug
    end
  end

  def down
    purge_plugin_data
    drop_table :test_plans
  end

  private

  def purge_plugin_data
    # Both ids are purged: installations that predate the plugin id rename keep
    # their settings under the historical name.
    Setting.where(:name => %w[plugin_redmine_testcase_management plugin_testcase_management]).delete_all if defined?(Setting)
    EnabledModule.where(:name => 'testcase_management').delete_all if defined?(EnabledModule)
    Query.where(:type => %w[TestCaseQuery TestPlanQuery TestCaseExecutionQuery]).delete_all if defined?(Query)

    if defined?(Attachment)
      Attachment.where(:container_type => %w[TestCase TestCaseExecution]).find_each do |attachment|
        attachment.destroy
      rescue StandardError
        nil
      end
    end

    return unless defined?(Role)

    Role.find_each do |role|
      permissions = Array(role.permissions)
      remaining = permissions - PLUGIN_PERMISSIONS
      next if remaining.size == permissions.size

      role.permissions = remaining
      role.save(:validate => false)
    end
  end
end
