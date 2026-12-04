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
    user = User.find_by(email: email)
    return failure(INVALID) unless user&.active && user.authenticate(password.to_s)

    if user.invited?
      # Only an account that still has the initial password gets here: an invited member's password is
      # unknown. The initial password starts no session; its owner chooses a new one through the link.
      return failure(INVALID) unless password == User::INITIAL_PASSWORD

      AccountMailer.password_link(user, user.password_link_token).deliver_now
      return failure(RENEWAL_REQUIRED)
    end

    session, refresh_token = Session.start(user)
    Result.new(session: session, refresh_token: refresh_token, errors: {})
  end

  def self.failure(errors) = Result.new(session: nil, refresh_token: nil, errors: errors)
end
