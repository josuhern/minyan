class UserType < ApplicationRecord
  ROOT = "Root".freeze
  ADMIN = "Admin".freeze
  USER = "User".freeze

  has_many :users, dependent: :destroy

  # Locked before the members are destroyed: a member written into it at the same moment waits, or is
  # waited for and destroyed with the others (User#lock_synagogue_and_user_type). Its members are
  # locked next, by id, and then all their answers (Minyanim.lock_for_deletion), before any of them is
  # destroyed: the deletion of a service that two of them answered destroys its answers in its own
  # order.
  before_destroy prepend: true do
    lock!
    Minyanim.lock_for_deletion(Minyanim.where(user_id: users.order(:id).lock.pluck(:id)))
  end

  validates :name, uniqueness: true
  # A much longer name would not fit the unique index on the name. A user type that already has one
  # keeps it while the name does not change.
  validates :name, length: { maximum: 255 }, if: -> { new_record? || will_save_change_to_name? }
end
