class UserType < ApplicationRecord
  ROOT = "Root".freeze
  ADMIN = "Admin".freeze
  USER = "User".freeze

  has_many :users, dependent: :destroy

  validates :name, uniqueness: true
end
