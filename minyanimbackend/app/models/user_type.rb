class UserType < ApplicationRecord
  ROOT = "Root".freeze
  ADMIN = "Admin".freeze
  USER = "User".freeze

  has_many :users, dependent: :destroy

  # Locked before the members are destroyed: a member written into it at the same moment waits, or is
  # waited for and destroyed with the others (User#lock_synagogue_and_user_type).
  before_destroy -> { lock! }, prepend: true

  validates :name, uniqueness: true
  # A much longer name would not fit the unique index on the name. A user type that already has one
  # keeps it while the name does not change.
  validates :name, length: { maximum: 255 }, if: -> { new_record? || will_save_change_to_name? }
end
