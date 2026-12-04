require "test_helper"
require Rails.root.join("db/migrate/20261204000001_add_password_state_to_users").to_s

class PasswordStateMigrationTest < ActiveSupport::TestCase
  test "an account with the initial password is left invited; any other counts as having chosen its password" do
    User.update_all(password_set_at: nil)

    AddPasswordStateToUsers.new.backfill

    assert users(:legacy).reload.invited?
    member = users(:member).reload
    assert_not member.invited?
    assert_equal member.updated_at, member.password_set_at
  end

  # Checking every hash takes a fraction of a second per account: it must not run while the new
  # columns' lock on users is held, which a migration's single transaction would hold to the end.
  test "the columns are added outside one transaction with the backfill, and a second run changes nothing" do
    assert AddPasswordStateToUsers.disable_ddl_transaction

    chosen_earlier = 1.year.ago.round
    users(:member).update_column(:password_set_at, chosen_earlier)
    AddPasswordStateToUsers.new.backfill
    assert_equal chosen_earlier, users(:member).reload.password_set_at
  end
end
