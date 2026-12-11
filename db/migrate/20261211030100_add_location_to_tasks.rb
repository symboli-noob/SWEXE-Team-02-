class AddLocationToTasks < ActiveRecord::Migration[8.1]
  def change
    add_column :tasks, :location, :string
  end
end
