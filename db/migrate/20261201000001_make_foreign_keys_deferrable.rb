class MakeForeignKeysDeferrable < ActiveRecord::Migration[8.1]
  PLUGIN_TABLES = %w[
    test_plans
    test_cases
    test_plan_cases
    test_case_steps
    test_case_executions
  ].freeze

  def up
    rebuild_foreign_keys(true)
  end

  def down
    rebuild_foreign_keys(false)
  end

  private

  def rebuild_foreign_keys(deferrable)
    return unless connection.adapter_name.downcase.include?('postgresql')

    PLUGIN_TABLES.each do |table|
      next unless table_exists?(table)

      foreign_keys(table).each do |foreign_key|
        options = {
          :name => foreign_key.name,
          :column => foreign_key.column,
          :primary_key => foreign_key.primary_key
        }
        options[:deferrable] = :deferred if deferrable

        remove_foreign_key table, :name => foreign_key.name
        add_foreign_key table, foreign_key.to_table, **options
      end
    end
  end
end
