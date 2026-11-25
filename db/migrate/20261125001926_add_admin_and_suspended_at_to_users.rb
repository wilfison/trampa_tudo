class AddAdminAndSuspendedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.boolean :admin, default: false, null: false
      t.datetime :suspended_at
    end
  end
end
