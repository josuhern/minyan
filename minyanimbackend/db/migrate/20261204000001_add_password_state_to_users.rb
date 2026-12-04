# Records whether a member ever chose their own password, and when their last password link was sent.
#
# Existing accounts: one that still has the initial password (123456) keeps password_set_at null, so
# its next sign-in mails a password link instead of starting a session. Any other account counts as
# having chosen its password when its row was last updated. No other column of an existing row changes.
class AddPasswordStateToUsers < ActiveRecord::Migration[8.1]
  INITIAL_PASSWORD = "123456".freeze

  class MigrationUser < ActiveRecord::Base
    self.table_name = "users"
  end

  def up
    add_column :users, :password_set_at, :datetime
    add_column :users, :password_link_sent_at, :datetime
    MigrationUser.reset_column_information
    backfill
  end

  def down
    remove_column :users, :password_link_sent_at
    remove_column :users, :password_set_at
  end

  # Public so that a test can run the rule on fixtures.
  def backfill
    chosen = MigrationUser.pluck(:id, :password_digest).reject { |_id, digest| initial_password?(digest) }.map(&:first)
    chosen.each_slice(500) do |ids|
      MigrationUser.where(id: ids).update_all("password_set_at = updated_at")
    end
  end

  private
    def initial_password?(digest)
      digest.present? && BCrypt::Password.new(digest) == INITIAL_PASSWORD
    rescue BCrypt::Errors::InvalidHash
      false
    end
end
