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
        replaced_at, session_id = replaced_token(presented)
        lock.find_by(id: session_id)&.destroy! if replaced_at && replaced_at < REPLACED_TOKEN_GRACE.ago
        nil
      end
    end
  end

  # When the token was replaced and by which session, or nil. The code before replaced_refresh_tokens
  # recorded a rotation only in previous_token_digest and rotated_at; while it still serves during a
  # deployment, after the migration ran, a token it replaced is found there.
  def self.replaced_token(digest)
    ReplacedRefreshToken.where(token_digest: digest).pick(:replaced_at, :session_id) ||
      where(previous_token_digest: digest).where.not(rotated_at: nil).pick(:rotated_at, :id)
  end
  private_class_method :replaced_token

  def usable? = expires_at.future? && user.active

  # Every replaced token is kept in replaced_refresh_tokens, which the refresh checks.
  # previous_token_digest and rotated_at still describe the last rotation, as before. The last
  # rotation may have been the code's before replaced_refresh_tokens (see replaced_token), which
  # wrote only those two columns: it is kept in replaced_refresh_tokens before they are overwritten.
  def rotate_from(presented)
    token = SecureRandom.urlsafe_base64(32)
    now = Time.current
    if previous_token_digest && rotated_at
      ReplacedRefreshToken.insert({ session_id: id, token_digest: previous_token_digest, replaced_at: rotated_at },
                                  unique_by: :token_digest)
    end
    replaced_refresh_tokens.create!(token_digest: presented, replaced_at: now)
    update!(token_digest: self.class.digest(token), previous_token_digest: presented,
            rotated_at: now, expires_at: now + LIFETIME)
    [ self, token ]
  end
end
