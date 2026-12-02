class RemoveTestProjects < ActiveRecord::Migration[5.2]
  def up
    remove_reference :test_cases, :test_project
    remove_reference :test_case_executions, :test_project
    remove_reference :test_plans, :test_project
    drop_table :test_projects
  end

  def down
    create_table :test_projects do |t|
      t.belongs_to :project, foreign_key: true, type: :integer
    end
    add_reference :test_plans, :test_project, foreign_key: true
    add_reference :test_cases, :test_project, foreign_key: true
    add_reference :test_case_executions, :test_project, foreign_key: true
  end
end
