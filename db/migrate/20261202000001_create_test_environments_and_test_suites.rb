# Adds the project-level catalogue records that test cases can reference:
# test environments and test suites. The legacy free-text
# test_cases.environment column is kept in sync with the referenced environment
# so existing queries, exports and the REST API keep working unchanged.
class CreateTestEnvironmentsAndTestSuites < ActiveRecord::Migration[7.2]
  def up
    create_table :test_environments do |t|
      t.references :project, null: false, index: false
      t.string :name, null: false, limit: 255
      t.text :description
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :test_environments, [:project_id, :name], unique: true
    add_index :test_environments, [:project_id, :position]

    create_table :test_suites do |t|
      t.references :project, null: false, index: false
      t.references :parent, null: true, index: false
      t.string :name, null: false, limit: 255
      t.text :description
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :test_suites, [:project_id, :name], unique: true
    add_index :test_suites, [:project_id, :position]

    add_column :test_cases, :test_environment_id, :integer
    add_column :test_cases, :test_suite_id, :integer
    add_index :test_cases, :test_environment_id
    add_index :test_cases, :test_suite_id
    add_foreign_key :test_cases, :test_environments, :deferrable => :deferred
    add_foreign_key :test_cases, :test_suites, :deferrable => :deferred

    backfill_environments_from_free_text
  end

  def down
    remove_foreign_key :test_cases, :test_suites
    remove_foreign_key :test_cases, :test_environments
    remove_index :test_cases, :test_suite_id
    remove_index :test_cases, :test_environment_id
    remove_column :test_cases, :test_suite_id
    remove_column :test_cases, :test_environment_id
    drop_table :test_suites
    drop_table :test_environments
  end

  private

  # Turn the existing free-text values into catalogue records so no data is
  # lost; the original string stays in test_cases.environment.
  def backfill_environments_from_free_text
    rows = select_rows(
      "SELECT DISTINCT project_id, environment FROM test_cases " \
      "WHERE environment IS NOT NULL AND environment <> ''"
    )
    rows.each do |project_id, environment|
      next if project_id.nil?

      quoted_name = connection.quote(environment.to_s.strip[0, 255])
      quoted_project = connection.quote(project_id)
      execute <<-SQL.squish
        INSERT INTO test_environments (project_id, name, position, created_at, updated_at)
        SELECT #{quoted_project}, #{quoted_name}, 0, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
        WHERE NOT EXISTS (
          SELECT 1 FROM test_environments
          WHERE project_id = #{quoted_project} AND name = #{quoted_name}
        )
      SQL
      execute <<-SQL.squish
        UPDATE test_cases
        SET test_environment_id = (
          SELECT id FROM test_environments
          WHERE project_id = #{quoted_project} AND name = #{quoted_name}
        )
        WHERE project_id = #{quoted_project} AND environment = #{quoted_name}
      SQL
    end
  end
end
