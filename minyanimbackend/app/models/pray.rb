class Pray < ApplicationRecord
  belongs_to :synagogue
  has_many :minyanims, dependent: :destroy

  # Locked before the answers are destroyed: an answer written to it at the same moment waits, or is
  # waited for and destroyed with the others (Minyanim#lock_user_and_pray). A service already deleted
  # by another request has nothing to lock, and its deletion goes on as before.
  before_destroy -> { self.class.where(id: id).lock.pluck(:id) }, prepend: true
end
