class AuthorizeApiRequest
  # Returns the session the request's access token belongs to, or nil. The token is sent raw or after
  # "Bearer"; it must name a session that still exists, has not expired, and belongs to an active member.
  # Tokens issued before sessions existed carry no session_id and are refused.
  def self.call(headers)
    token = headers["Authorization"].presence&.split(" ")&.last
    return unless token

    payload = JsonWebToken.decode(token)
    return if payload[:session_id].blank?

    session = Session.includes(:user).find_by(id: payload[:session_id], user_id: payload[:user_id])
    session if session&.usable?
  rescue JWT::DecodeError
    nil
  end
end
