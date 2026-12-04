# One sign-in on one device or browser. The refresh token is stored only as its SHA-256 digest and
# rotates on every use; the session lasts while it is refreshed at least once every 30 days.
class Session < ApplicationRecord
  LIFETIME = 30.days
  # Two tabs of one browser may refresh at once: the token a rotation replaced is refused for this
  # long without harm. Presented later, it was stolen, and the session ends.
  REPLACED_TOKEN_GRACE = 60.seconds

  belongs_to :user

  def self.digest(token) = Digest::SHA256.hexdigest(token)

  # Starts a session for the user. Returns the row and the plain refresh token.
  def self.start(user)
    user.sessions.where(expires_at: ..Time.current).delete_all
    token = SecureRandom.urlsafe_base64(32)
    session = user.sessions.create!(token_digest: digest(token), expires_at: LIFETIME.from_now)
    [ session, token ]
  end

  # Exchanges a refresh token for a new one. Returns the row and the new plain token, or nil when
  # the token is unknown, replaced, or expired, or its member is not active.
  def self.rotate(plain_token)
    return if plain_token.blank?

    presented = digest(plain_token.to_s)
    transaction do
      session = lock.find_by(token_digest: presented)
      if session&.usable?
        session.rotate_from(presented)
      elsif session
        session.destroy!
        nil
      else
        replaced = lock.find_by(previous_token_digest: presented)
        replaced.destroy! if replaced && replaced.rotated_at < REPLACED_TOKEN_GRACE.ago
        nil
      end
    end
  end

  def usable? = expires_at.future? && user.active

  def rotate_from(presented)
    token = SecureRandom.urlsafe_base64(32)
    update!(token_digest: self.class.digest(token), previous_token_digest: presented,
            rotated_at: Time.current, expires_at: LIFETIME.from_now)
    [ self, token ]
  end
end
