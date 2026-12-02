class RemoveScheduledDateFromTestCases < ActiveRecord::Migration[5.2]
  def up
    remove_column :test_cases, :scheduled_date
  end

  def down
    add_column :test_cases, :scheduled_date, :datetime
  end
end
