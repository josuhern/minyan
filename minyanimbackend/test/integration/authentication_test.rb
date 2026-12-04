require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "valid credentials start a session and return its access and refresh tokens" do
    assert_difference -> { users(:member).sessions.count } => 1 do
      post "/authenticate", params: { email: "ana@example.com", password: PASSWORD }, as: :json
    end

    assert_response :success
    assert_equal %w[ auth_token expires_in refresh_token ], json.keys.sort
    assert_equal 900, json["expires_in"]
    payload = JsonWebToken.decode(json["auth_token"])
    member = users(:member)
    session = member.sessions.sole
    assert_equal [ member.id, member.user_type_id, member.synagogue_id, session.id ],
                 payload.values_at(:user_id, :user_type_id, :synagogue_id, :session_id)
    assert_in_delta 15.minutes.from_now.to_i, payload[:exp], 5
    assert_equal Session.digest(json["refresh_token"]), session.token_digest
    assert_in_delta 30.days.from_now, session.expires_at, 5
  end

  test "wrong password, unknown email, inactive and invited members are refused the same way" do
    [ [ "ana@example.com", "nope-nope" ], [ "nobody@example.com", PASSWORD ], [ "dan@example.com", PASSWORD ],
      [ "ira@example.com", PASSWORD ], [ "ira@example.com", User::INITIAL_PASSWORD ] ].each do |email, password|
      assert_no_difference -> { Session.count } do
        post "/authenticate", params: { email: email, password: password }, as: :json
      end

      assert_response :unauthorized
      assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, json)
    end
    assert_no_emails
  end

  test "sign-in finds the account whatever the case of the email" do
    users(:member).update_column(:email, "Ana.Levi@Example.com")

    [ "ana.levi@example.com", " ANA.LEVI@EXAMPLE.COM ", "Ana.Levi@Example.com" ].each do |email|
      post "/authenticate", params: { email: email, password: PASSWORD }, as: :json

      assert_response :success
      assert_equal users(:member).id, JsonWebToken.decode(json["auth_token"])[:user_id]
    end
  end

  test "an email that matches two accounts only in another case matches none, and an exact match wins" do
    users(:member).update_column(:email, "Shared@Example.com")
    users(:admin).update_column(:email, "shared@example.COM")

    post "/authenticate", params: { email: "shared@example.com", password: PASSWORD }, as: :json
    assert_response :unauthorized

    post "/authenticate", params: { email: "Shared@Example.com", password: PASSWORD }, as: :json
    assert_response :success
    assert_equal users(:member).id, JsonWebToken.decode(json["auth_token"])[:user_id]
    assert_equal [ "Shared@Example.com", "shared@example.COM" ], [ users(:member).reload.email, users(:admin).reload.email ]
  end

  test "a blank or missing email never matches an account without an email" do
    users(:member).update_column(:email, nil)
    users(:admin).update_column(:email, "")

    [ nil, "", "  " ].each do |email|
      [ PASSWORD, nil, "" ].each do |password|
        post "/authenticate", params: { email: email, password: password }.compact, as: :json

        assert_response :unauthorized
        assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, json)
      end
      assert_no_emails do
        post "/forgotPassword", params: { email: email }.compact, as: :json
      end
      assert_response :no_content
    end
  end

  test "the initial password starts no session and mails a link that sets a password" do
    assert_emails 1 do
      assert_no_difference -> { Session.count } do
        post "/authenticate", params: { email: "lea@example.com", password: User::INITIAL_PASSWORD }, as: :json
      end
    end

    assert_response :unauthorized
    assert_equal({ "error" => { "user_authentication" => "password renewal required" } }, json)
    assert_equal [ "lea@example.com" ], ActionMailer::Base.deliveries.last.to

    post "/setPassword", params: { token: mailed_password_link_token, password: "my own choice" }, as: :json
    assert_response :no_content

    post "/authenticate", params: { email: "lea@example.com", password: "my own choice" }, as: :json
    assert_response :success
    post "/authenticate", params: { email: "lea@example.com", password: User::INITIAL_PASSWORD }, as: :json
    assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, json)
  end

  test "the initial password is invalid credentials for an account that chose another" do
    post "/authenticate", params: { email: "ben@example.com", password: User::INITIAL_PASSWORD }, as: :json
    assert_response :unauthorized
    assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, json)
    assert_no_emails
  end

  test "the eleventh sign-in attempt within 3 minutes is refused" do
    10.times do
      post "/authenticate", params: { email: "ana@example.com", password: "wrong-one" }, as: :json
      assert_response :unauthorized
    end

    post "/authenticate", params: { email: "ana@example.com", password: PASSWORD }, as: :json
    assert_response :too_many_requests
    assert_equal({ "error" => "Too many attempts" }, json)

    travel 3.minutes + 1.second do
      post "/authenticate", params: { email: "ana@example.com", password: PASSWORD }, as: :json
      assert_response :success
    end
  end

  test "protected endpoints require a valid token" do
    [ {}, { "Authorization" => "not-a-jwt" }, { "Authorization" => "Bearer not-a-jwt" } ].each do |headers|
      get "/users", headers: headers

      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "an access token stops working 15 minutes after it was issued" do
    headers = auth_headers(users(:member))

    travel 14.minutes do
      get "/user_types", headers: headers
      assert_response :success
    end
    travel 15.minutes + 1.second do
      get "/user_types", headers: headers
      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "a token without a session, as every token issued before sessions existed, is refused" do
    member = users(:member)
    old_token = JsonWebToken.encode(user_id: member.id, user_type_id: member.user_type_id, synagogue_id: member.synagogue_id)

    get "/user_types", headers: { "Authorization" => old_token }

    assert_response :unauthorized
  end

  test "a token whose session was deleted is refused" do
    session, _refresh_token = Session.start(users(:member))
    headers = { "Authorization" => "Bearer #{access_token(users(:member), session)}" }
    session.destroy!

    get "/user_types", headers: headers

    assert_response :unauthorized
  end

  test "a token naming another member's session is refused" do
    session, _refresh_token = Session.start(users(:member))

    get "/user_types", headers: { "Authorization" => "Bearer #{access_token(users(:admin), session)}" }

    assert_response :unauthorized
  end

  test "deleting a member ends their sessions at once" do
    headers = auth_headers(users(:member))
    delete "/users/#{users(:member).id}", headers: auth_headers(users(:admin))
    assert_response :no_content
    assert_equal 0, Session.where(user_id: users(:member).id).count

    get "/user_types", headers: headers

    assert_response :unauthorized
  end

  test "deactivating a member ends their sessions at once" do
    headers = auth_headers(users(:member))
    put "/users/#{users(:member).id}", params: { active: false }, headers: auth_headers(users(:admin)), as: :json
    assert_response :success
    assert_equal 0, users(:member).sessions.count

    get "/user_types", headers: headers

    assert_response :unauthorized
  end

  test "tokens signed with another key are rejected" do
    session, _refresh_token = Session.start(users(:root))
    payload = { user_id: users(:root).id, session_id: session.id, exp: 10.minutes.from_now.to_i }
    # The previous production setup signed tokens with an empty key, so anyone could forge them.
    # The jwt gem refuses to sign with an empty key, so build that token by hand.
    signing_input = [ { alg: "HS256", typ: "JWT" }, payload ].map { Base64.urlsafe_encode64(it.to_json, padding: false) }.join(".")
    empty_key_token = "#{signing_input}.#{Base64.urlsafe_encode64(OpenSSL::HMAC.digest('SHA256', '', signing_input), padding: false)}"

    [ empty_key_token, JWT.encode(payload, "some-other-secret", "HS256") ].each do |forged|
      get "/users", headers: { "Authorization" => forged }

      assert_response :unauthorized
    end
  end

  test "the token is accepted raw and after Bearer" do
    session, _refresh_token = Session.start(users(:root))
    token = access_token(users(:root), session)

    [ token, "Bearer #{token}" ].each do |header|
      get "/user_types", headers: { "Authorization" => header }
      assert_response :success
    end
  end

  test "the public routes answer the same whatever role's token comes with them" do
    [ users(:member), users(:admin), users(:root) ].each_with_index do |user, i|
      headers = auth_headers(user)

      post "/authenticate", params: { email: "ana@example.com", password: PASSWORD }, headers: headers, as: :json
      assert_response :success
      assert_equal users(:member).id, JsonWebToken.decode(json["auth_token"])[:user_id]

      post "/session/refresh", params: { refresh_token: json["refresh_token"] }, headers: headers, as: :json
      assert_response :success
      assert_equal users(:member).id, JsonWebToken.decode(json["auth_token"])[:user_id]

      post "/forgotPassword", params: { email: "ana@example.com" }, headers: headers, as: :json
      assert_response :no_content

      post "/setPassword", params: { token: mailed_password_link_token, password: "new-password-#{i}" }, headers: headers, as: :json
      assert_response :no_content
      assert users(:member).reload.authenticate("new-password-#{i}")

      post "/registerSynagogue", params: { synagogue: { name: "Ohel #{i}" },
                                           user: { name: "Eli", lastname: "Stern", email: "eli#{i}@example.com", password: "chosen-by-eli" } },
                                 headers: headers, as: :json
      assert_response :created
      assert_equal user_types(:admin).id, User.find_by!(email: "eli#{i}@example.com").user_type_id

      users(:member).update!(password: PASSWORD)
    end
  end
end
