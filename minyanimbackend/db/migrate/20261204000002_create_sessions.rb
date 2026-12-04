# One row per sign-in. The refresh token is stored only as its SHA-256 digest.
class CreateSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :sessions, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, index: true, foreign_key: { on_delete: :cascade }
      t.string :token_digest, null: false, index: { unique: true }
      t.string :previous_token_digest, index: true
      t.datetime :rotated_at
      t.datetime :expires_at, null: false

      t.timestamps
    end
  end
end
