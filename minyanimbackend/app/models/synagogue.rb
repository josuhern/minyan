class Synagogue < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :prays, dependent: :destroy

  # Locked before the members are destroyed: a member written into it at the same moment waits, or is
  # waited for and destroyed with the others (User#lock_synagogue_and_user_type). Its members and its
  # services are locked next, each by id, before any of them is destroyed: destroying a member deletes
  # the member's answers, some of them to the synagogue's services, and the deletion of one of those
  # services at the same moment locks the service before its answers. Locking the services only when
  # their turn came would make each deletion wait for the other.
  before_destroy -> { lock!; users.order(:id).lock.pluck(:id); prays.order(:id).lock.pluck(:id) }, prepend: true
end
