# A validade da sessão e a limpeza diária das vencidas filtram por updated_at.
class AddUpdatedAtIndexToSessions < ActiveRecord::Migration[8.1]
  def change
    add_index :sessions, :updated_at
  end
end
