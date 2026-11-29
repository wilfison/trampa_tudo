# Assinatura de Web Push de um navegador. Presa à sessão de login: sair da conta
# (ou a sessão vencer) apaga a assinatura e o aparelho para de receber avisos.
class CreatePushSubscriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :push_subscriptions do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.references :session, null: false, foreign_key: { on_delete: :cascade }
      t.text :endpoint, null: false
      t.string :p256dh_key, null: false
      t.string :auth_key, null: false
      t.string :user_agent
      t.timestamps

      t.index :endpoint, unique: true
    end
  end
end
