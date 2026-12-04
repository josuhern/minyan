# Signs and verifies the API's JSON Web Tokens (HS256, keyed with the app's secret_key_base).
class JsonWebToken
  ALGORITHM = "HS256".freeze
  LIFETIME = 15.minutes

  def self.encode(payload, exp = LIFETIME.from_now)
    JWT.encode(payload.merge(exp: exp.to_i), secret, ALGORITHM)
  end

  # Returns the payload, or raises JWT::DecodeError for a malformed, forged or expired token.
  def self.decode(token)
    payload, _header = JWT.decode(token, secret, true, algorithm: ALGORITHM)
    payload.with_indifferent_access
  end

  def self.secret
    Rails.application.secret_key_base
  end
end
