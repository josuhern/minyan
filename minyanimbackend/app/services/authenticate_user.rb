# Exchanges an email and password for a new session.
#
#   result = AuthenticateUser.call(email, password)
#   result.success?      # => true when the credentials belong to an active member who chose a password
#   result.session       # => the Session started
#   result.refresh_token # => its plain refresh token
#   result.errors        # => { user_authentication: "invalid credentials" } on failure, or
#                        #    { user_authentication: "password renewal required" } for the initial password
class AuthenticateUser
  INVALID = { user_authentication: "invalid credentials" }.freeze
  RENEWAL_REQUIRED = { user_authentication: "password renewal required" }.freeze

  Result = Data.define(:session, :refresh_token, :errors) do
    def success? = errors.empty?
  end

  def self.call(email, password)
    user = User.find_by_email(email)
    return failure(INVALID) unless user&.active && user.authenticate(password.to_s)

    if user.invited?
      # Only an account that still has the initial password gets here: an invited member's password is
      # unknown. The initial password starts no session; its owner chooses a new one through the link.
      return failure(INVALID) unless password == User::INITIAL_PASSWORD

      AccountMailer.password_link(user, user.password_link_token).deliver_now
      return failure(RENEWAL_REQUIRED)
    end

    start_session(user)
  end

  # Starts the session with the member's row locked, and only if the password that was checked is
  # still the member's and they are still active. A password change, a password link, or a
  # deactivation that finished while the password was being checked ended every session already;
  # one started after it would survive them. While the row is locked, they wait for the session to
  # be saved, and then end it. A member deleted while the password was being checked is gone when
  # the row is locked: the sign-in fails as for an unknown email.
  def self.start_session(user)
    checked_digest = user.password_digest
    session, refresh_token = User.transaction do
      user.lock!
      Session.start(user) if user.active && !user.invited? && user.password_digest == checked_digest
    end
    return failure(INVALID) unless session

    Result.new(session: session, refresh_token: refresh_token, errors: {})
  rescue ActiveRecord::RecordNotFound
    failure(INVALID)
  end

  def self.failure(errors) = Result.new(session: nil, refresh_token: nil, errors: errors)
end
