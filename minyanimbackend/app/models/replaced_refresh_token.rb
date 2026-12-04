# A refresh token a session replaced, stored only as its SHA-256 digest. Presented again within 60
# seconds of its replacement it is refused (two tabs refreshing at once); later, it was stolen, and
# the session ends.
class ReplacedRefreshToken < ApplicationRecord
  belongs_to :session
end
