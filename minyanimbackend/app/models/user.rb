class User < ApplicationRecord
  # Password assigned to accounts created through registration or by an admin.
  DEFAULT_PASSWORD = "123456".freeze

  belongs_to :user_type
  belongs_to :synagogue
  has_many :minyanims, dependent: :destroy
  has_secure_password

  # Backed by a unique index; validating first returns 422 instead of a database error.
  validates :email, uniqueness: true
end
