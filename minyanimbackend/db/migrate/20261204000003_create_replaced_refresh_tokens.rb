# Every refresh token a session replaced, stored only as its SHA-256 digest, so that a replaced token
# presented more than 60 seconds after its replacement ends the session, however many rotations ago
# it was replaced (sessions.previous_token_digest remembers only the last one).
#
# Existing sessions: the token each one's last rotation replaced is copied from
# sessions.previous_token_digest, with the time of that rotation. Tokens replaced earlier were never
# stored and cannot be recovered; presented again, they are refused without ending the session, as
# before. No existing row changes.
class CreateReplacedRefreshTokens < ActiveRecord::Migration[8.1]
  def up
    create_table :replaced_refresh_tokens, id: :uuid do |t|
      t.references :session, type: :uuid, null: false, index: true, foreign_key: { on_delete: :cascade }
      t.string :token_digest, null: false, index: { unique: true }
      t.datetime :replaced_at, null: false
    end
    backfill
  end

  def down
    drop_table :replaced_refresh_tokens
  end

  # Public so that a test can run it on fixtures.
  def backfill
    execute <<~SQL.squish
      INSERT INTO replaced_refresh_tokens (session_id, token_digest, replaced_at)
      SELECT id, previous_token_digest, rotated_at FROM sessions
      WHERE previous_token_digest IS NOT NULL AND rotated_at IS NOT NULL
      ON CONFLICT (token_digest) DO NOTHING
    SQL
  end
end
