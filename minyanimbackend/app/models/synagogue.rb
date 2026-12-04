class Synagogue < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :prays, dependent: :destroy

  # Locked before the members are destroyed: a member written into it at the same moment waits, or is
  # waited for and destroyed with the others (User#lock_synagogue_and_user_type). Its members and its
  # services are locked next, each by id, before any of them is destroyed: destroying a member deletes
  # the member's answers, some of them to the synagogue's services, and the deletion of one of those
  # services at the same moment locks the service before its answers. Locking the services only when
  # their turn came would make each deletion wait for the other. All the answers of its members and
  # of its services are locked last, at once (Minyanim.lock_for_deletion): a member may have answered
  # a service of another synagogue, whose deletion destroys its answers in its own order.
  before_destroy prepend: true do
    lock!
    user_ids = users.order(:id).lock.pluck(:id)
    pray_ids = prays.order(:id).lock.pluck(:id)
    Minyanim.lock_for_deletion(Minyanim.where(user_id: user_ids).or(Minyanim.where(pray_id: pray_ids)))
  end
end
