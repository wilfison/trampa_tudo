class AddEmailVerificationToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.datetime :email_verified_at
      t.string :email_verification_code_digest
      t.datetime :email_verification_code_sent_at
      t.integer :email_verification_attempts, default: 0, null: false
    end
  end
end
