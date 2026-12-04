class UserType < ApplicationRecord
  ROOT = "Root".freeze
  ADMIN = "Admin".freeze
  USER = "User".freeze

  has_many :users, dependent: :destroy

  validates :name, uniqueness: true
  # A much longer name would not fit the unique index on the name. A user type that already has one
  # keeps it while the name does not change.
  validates :name, length: { maximum: 255 }, if: -> { new_record? || will_save_change_to_name? }
end
