# Records whether a member ever chose their own password, and when their last password link was sent.
#
# Existing accounts: one that still has the initial password (123456) keeps password_set_at null, so
# its next sign-in mails a password link instead of starting a session. Any other account counts as
# having chosen its password when its row was last updated. No other column of an existing row changes.
#
# Telling the initial password apart takes one bcrypt check per account (about 0.2 s each), so this
# migration runs without one wrapping transaction: each column is added in a statement of its own,
# which releases its lock on users at once, and the backfill then updates the rows in batches. A run
# that stops halfway can be run again: the columns are added only if missing, and only rows whose
# password_set_at is still null are looked at.
class AddPasswordStateToUsers < ActiveRecord::Migration[8.1]
  INITIAL_PASSWORD = "123456".freeze

  disable_ddl_transaction!

  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  def up
    add_column :users, :password_set_at, :datetime, if_not_exists: true
    add_column :users, :password_link_sent_at, :datetime, if_not_exists: true
    MigrationUser.reset_column_information
    backfill
  end

  def down
    remove_column :users, :password_link_sent_at
    remove_column :users, :password_set_at
  end

  # Public so that a test can run the rule on fixtures.
  def backfill
    pending = MigrationUser.where(password_set_at: nil)
    chosen = pending.pluck(:id, :password_digest).reject { |_id, digest| initial_password?(digest) }.map(&:first)
    chosen.each_slice(500) do |ids|
      MigrationUser.where(id: ids, password_set_at: nil).update_all("password_set_at = updated_at")
    end
  end

  private
    def initial_password?(digest)
      digest.present? && BCrypt::Password.new(digest) == INITIAL_PASSWORD
    rescue BCrypt::Errors::InvalidHash
      false
    end
end
