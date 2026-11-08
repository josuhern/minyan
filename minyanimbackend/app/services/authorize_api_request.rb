# Resolves the user for a request from its Authorization header.
# Accepts either the raw token or "Bearer <token>". Returns nil when the header is
# missing, the token is invalid, or its user no longer exists.
class AuthorizeApiRequest
  def self.call(headers)
    token = headers["Authorization"].presence&.split(" ")&.last
    return unless token

    User.find_by(id: JsonWebToken.decode(token)[:user_id])
  rescue JWT::DecodeError
    nil
  end
end
