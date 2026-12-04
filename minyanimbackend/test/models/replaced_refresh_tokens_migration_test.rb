require "test_helper"
require Rails.root.join("db/migrate/20261204000003_create_replaced_refresh_tokens").to_s

class ReplacedRefreshTokensMigrationTest < ActiveSupport::TestCase
  test "the token each existing session's last rotation replaced is kept, and ends the session after 60 seconds" do
    session, _token = Session.start(users(:member))
    rotated_at = 10.minutes.ago.round
    session.update_columns(previous_token_digest: Session.digest("replaced-before-the-fix"), rotated_at: rotated_at)
    never_rotated, _token = Session.start(users(:admin))

    ActiveRecord::Migration.suppress_messages do
      CreateReplacedRefreshTokens.new.backfill
      CreateReplacedRefreshTokens.new.backfill
    end

    replaced = ReplacedRefreshToken.sole
    assert_equal [ session.id, Session.digest("replaced-before-the-fix"), rotated_at ],
                 replaced.values_at(:session_id, :token_digest, :replaced_at)
    assert_not ReplacedRefreshToken.exists?(session_id: never_rotated.id)

    assert_nil Session.rotate("replaced-before-the-fix")
    assert_not Session.exists?(session.id)
    assert Session.exists?(never_rotated.id)
  end
end
