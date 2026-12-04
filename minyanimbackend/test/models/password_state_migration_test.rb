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
end
