class AuthorizeApiRequest
  # Returns the active user the request's token belongs to, or nil.
  def self.call(headers)
    token = headers["Authorization"].presence&.split(" ")&.last
    return unless token

    User.find_by(id: JsonWebToken.decode(token)[:user_id], active: true)
  rescue JWT::DecodeError
    nil
  end
end
