class AddTestPlansRefToTestCases < ActiveRecord::Migration[5.2]
  def up
    remove_reference :test_cases, :test_plan
    create_table :test_case_test_plans do |t|
      t.references :test_case, foreign_key: true
      t.references :test_plan, foreign_key: true
    end
  end

  def down
    drop_table :test_case_test_plans
    add_reference :test_cases, :test_plan, foreign_key: true
  end
end
