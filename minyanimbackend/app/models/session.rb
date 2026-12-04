# One sign-in on one device or browser. The refresh token is stored only as its SHA-256 digest and
# rotates on every use; the session lasts while it is refreshed at least once every 30 days.
class Session < ApplicationRecord
  LIFETIME = 30.days
  # Two tabs of one browser may refresh at once: a token a rotation replaced is refused for this
  # long after its replacement without harm. Presented later, it was stolen, and the session ends,
  # however many rotations ago it was replaced.
  REPLACED_TOKEN_GRACE = 60.seconds

  belongs_to :user
  # Deleted with the session by the database (foreign key with on_delete: cascade).
  has_many :replaced_refresh_tokens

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
        replaced = ReplacedRefreshToken.find_by(token_digest: presented)
        lock.find_by(id: replaced.session_id)&.destroy! if replaced && replaced.replaced_at < REPLACED_TOKEN_GRACE.ago
        nil
      end
    end
  end

  def usable? = expires_at.future? && user.active

  # Every replaced token is kept in replaced_refresh_tokens, which the refresh checks.
  # previous_token_digest and rotated_at still describe the last rotation, as before.
  def rotate_from(presented)
    token = SecureRandom.urlsafe_base64(32)
    now = Time.current
    replaced_refresh_tokens.create!(token_digest: presented, replaced_at: now)
    update!(token_digest: self.class.digest(token), previous_token_digest: presented,
            rotated_at: now, expires_at: now + LIFETIME)
    [ self, token ]
  end
end
