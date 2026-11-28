# Trilha de auditoria. O alvo não tem FK: o evento sobrevive à exclusão da vaga ou da conta.
class CreateAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      t.references :actor, foreign_key: { to_table: :users, on_delete: :nullify }
      t.string :action, null: false
      t.string :subject_type
      t.bigint :subject_id
      t.string :subject_label
      t.jsonb :metadata, null: false, default: {}
      t.string :ip_address
      t.datetime :created_at, null: false

      t.index :created_at
      t.index :action
      t.index %i[ subject_type subject_id ]
    end
  end
end
