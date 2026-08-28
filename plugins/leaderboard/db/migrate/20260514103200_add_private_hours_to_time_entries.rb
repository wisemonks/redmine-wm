class AddPrivateHoursToTimeEntries < ActiveRecord::Migration[6.1]
  def change
    add_column :time_entries, :private_hours, :decimal, precision: 5, scale: 2, default: 0.0
  end
end
