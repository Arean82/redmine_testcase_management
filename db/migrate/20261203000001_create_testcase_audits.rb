# Change history for test cases, test plans and test case executions. The
# plugin owns this table (Redmine's journals table is issue-centric), which
# keeps uninstall simple: dropping the table removes the history with it.
class CreateTestcaseAudits < ActiveRecord::Migration[7.2]
  def up
    create_table :testcase_audits do |t|
      t.references :project, null: false, index: false
      t.string :auditable_type, null: false, limit: 64
      t.integer :auditable_id, null: false
      t.references :user, null: true, index: false
      t.string :action, null: false, limit: 16
      t.text :changes_data
      t.text :notes
      t.datetime :created_at, null: false
    end

    add_index :testcase_audits, [:auditable_type, :auditable_id, :created_at],
              name: 'index_testcase_audits_on_auditable'
    add_index :testcase_audits, [:project_id, :created_at]
    add_foreign_key :testcase_audits, :projects, :deferrable => :deferred,
                    :on_delete => :cascade
  end

  def down
    remove_foreign_key :testcase_audits, :projects
    drop_table :testcase_audits
  end
end
