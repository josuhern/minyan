require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "valid credentials return a token carrying the user's ids" do
    post "/authenticate", params: { email: "ana@example.com", password: "123456" }, as: :json

    assert_response :success
    payload = JsonWebToken.decode(json["auth_token"])
    member = users(:member)
    assert_equal [ member.id, member.user_type_id, member.synagogue_id ],
                 payload.values_at(:user_id, :user_type_id, :synagogue_id)
    assert_operator payload[:exp], :>, 98.years.from_now.to_i
  end

  test "wrong password, unknown email and inactive users are rejected the same way" do
    [ [ "ana@example.com", "nope" ], [ "nobody@example.com", "123456" ], [ "dan@example.com", "123456" ] ].each do |email, password|
      post "/authenticate", params: { email: email, password: password }, as: :json

      assert_response :unauthorized
      assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, json)
    end
  end

  test "protected endpoints require a valid token" do
    [ {}, { "Authorization" => "not-a-jwt" } ].each do |headers|
      get "/users", headers: headers

      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "a token is rejected once its user is deleted" do
    headers = auth_headers(users(:member))
    users(:member).destroy!

    get "/user_types", headers: headers

    assert_response :unauthorized
  end

  test "a token is rejected once its user is deactivated" do
    headers = auth_headers(users(:member))
    users(:member).update!(active: false)

    get "/user_types", headers: headers

    assert_response :unauthorized
  end

  test "tokens signed with another key are rejected" do
    payload = { user_id: users(:root).id, exp: 1.year.from_now.to_i }
    # The previous production setup signed tokens with an empty key, so anyone could forge them.
    # The jwt gem refuses to sign with an empty key, so build that token by hand.
    signing_input = [ { alg: "HS256", typ: "JWT" }, payload ].map { Base64.urlsafe_encode64(it.to_json, padding: false) }.join(".")
    empty_key_token = "#{signing_input}.#{Base64.urlsafe_encode64(OpenSSL::HMAC.digest('SHA256', '', signing_input), padding: false)}"

    [ empty_key_token, JWT.encode(payload, "some-other-secret", "HS256") ].each do |forged|
      get "/users", headers: { "Authorization" => forged }

      assert_response :unauthorized
    end
  end

  test "the Bearer prefix is accepted" do
    get "/user_types", headers: { "Authorization" => "Bearer #{auth_headers(users(:root))['Authorization']}" }

    assert_response :success
  end
end
