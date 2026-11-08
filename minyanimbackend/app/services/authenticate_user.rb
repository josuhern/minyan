# Exchanges an email and password for an API token.
#
#   result = AuthenticateUser.call(email, password)
#   result.success? # => true when the credentials belong to an active user
#   result.token    # => JWT carrying user_id, user_type_id and synagogue_id
#   result.errors   # => { user_authentication: "invalid credentials" } on failure
class AuthenticateUser
  Result = Data.define(:token, :errors) do
    def success? = errors.empty?
  end

  def self.call(email, password)
    user = User.find_by(email: email)

    if user&.authenticate(password) && user.active
      Result.new(
        token: JsonWebToken.encode(user_id: user.id, user_type_id: user.user_type_id, synagogue_id: user.synagogue_id),
        errors: {}
      )
    else
      Result.new(token: nil, errors: { user_authentication: "invalid credentials" })
    end
  end
end
