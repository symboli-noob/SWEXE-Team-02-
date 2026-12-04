class AddCompletedAtToTasks < ActiveRecord::Migration[8.1]
  def change
    # Existing completion times are unknown; do not infer them from updated_at.
    add_column :tasks, :completed_at, :datetime
  end
end
