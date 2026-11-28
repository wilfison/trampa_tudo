# Vínculo da conta com um provedor de login externo (por enquanto só o Google).
# Sem tokens: o app só usa o provedor para entrar, não chama a API dele.
class CreateIdentities < ActiveRecord::Migration[8.1]
  def change
    create_table :identities do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :provider, null: false
      t.string :uid, null: false
      t.timestamps

      t.index %i[ provider uid ], unique: true
      t.index %i[ user_id provider ], unique: true
    end
  end
end
