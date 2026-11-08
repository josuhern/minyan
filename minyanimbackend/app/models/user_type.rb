class UserType < ApplicationRecord
  has_many :users, dependent: :destroy

  # Backed by a unique index; validating first returns 422 instead of a database error.
  validates :name, uniqueness: true
end
