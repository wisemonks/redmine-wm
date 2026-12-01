class AddDailyTimeEntryLimitToUsers < ActiveRecord::Migration[6.1]
  def change
    add_column :users, :daily_time_entry_limit, :decimal, :precision => 7, :scale => 2,
               :null => false, :default => 8
  end
end
