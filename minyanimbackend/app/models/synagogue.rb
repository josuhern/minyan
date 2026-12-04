class Synagogue < ApplicationRecord
  has_many :users, dependent: :destroy
  has_many :prays, dependent: :destroy

  # Locked before the members are destroyed: a member written into it at the same moment waits, or is
  # waited for and destroyed with the others (User#lock_synagogue_and_user_type).
  before_destroy -> { lock! }, prepend: true
end
