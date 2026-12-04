require "test_helper"

class SessionsTest < ActionDispatch::IntegrationTest
  setup do
    @member = users(:member)
    @session, @refresh_token = Session.start(@member)
  end

  test "refresh returns a new access token and a new refresh token for the same session" do
    post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json

    assert_response :success
    assert_equal %w[ auth_token expires_in refresh_token ], json.keys.sort
    assert_not_equal @refresh_token, json["refresh_token"]
    assert_equal @session.id, JsonWebToken.decode(json["auth_token"])[:session_id]
    assert_equal Session.digest(json["refresh_token"]), @session.reload.token_digest

    get "/user_types", headers: { "Authorization" => "Bearer #{json['auth_token']}" }
    assert_response :success
  end

  test "refresh pushes the end of the session 30 days ahead" do
    travel 20.days do
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
      assert_response :success
      assert_in_delta 30.days.from_now, @session.reload.expires_at, 5
    end
  end

  test "a replaced refresh token is refused within 60 seconds and the session survives" do
    post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
    new_token = json["refresh_token"]

    travel 59.seconds do
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
      assert Session.exists?(@session.id)

      post "/session/refresh", params: { refresh_token: new_token }, as: :json
      assert_response :success
    end
  end

  test "a replaced refresh token presented after 60 seconds ends the session" do
    post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
    new_token = json["refresh_token"]

    travel 61.seconds do
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
      assert_response :unauthorized
      assert_not Session.exists?(@session.id)

      post "/session/refresh", params: { refresh_token: new_token }, as: :json
      assert_response :unauthorized
    end
  end

  # Refreshes the session with each token in turn and returns the last new one.
  def refresh_with(token)
    post "/session/refresh", params: { refresh_token: token }, as: :json
    assert_response :success
    json["refresh_token"]
  end

  test "a refresh token replaced two rotations ago, presented after 60 seconds, ends the session" do
    second = refresh_with(@refresh_token)
    third = refresh_with(second)

    travel 65.seconds do
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
      assert_not Session.exists?(@session.id)
      assert_not ReplacedRefreshToken.exists?(session_id: @session.id)

      post "/session/refresh", params: { refresh_token: third }, as: :json
      assert_response :unauthorized
    end
  end

  test "each replaced refresh token has its own 60 seconds from its replacement" do
    start = Time.current
    second = travel_to(start) { refresh_with(@refresh_token) }
    third = travel_to(start + 50.seconds) { refresh_with(second) }

    travel_to(start + 70.seconds) do
      # The second token was replaced 20 seconds ago: refused, and the session survives.
      post "/session/refresh", params: { refresh_token: second }, as: :json
      assert_response :unauthorized
      assert Session.exists?(@session.id)

      # The first was replaced 70 seconds ago: the session ends.
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
      assert_response :unauthorized
      assert_not Session.exists?(@session.id)

      post "/session/refresh", params: { refresh_token: third }, as: :json
      assert_response :unauthorized
    end
  end

  test "a replaced refresh token of another session does not end this one" do
    other_session, other_token = Session.start(users(:admin))
    refresh_with(other_token)
    current = refresh_with(@refresh_token)

    travel 65.seconds do
      post "/session/refresh", params: { refresh_token: other_token }, as: :json
      assert_response :unauthorized
      assert_not Session.exists?(other_session.id)
      assert Session.exists?(@session.id)

      refresh_with(current)
    end
  end

  test "an expired session is refused" do
    travel 30.days + 1.second do
      post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json

      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "the session of an inactive member is refused" do
    @member.update_column(:active, false)

    post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json

    assert_response :unauthorized
  end

  test "an unknown or missing refresh token is refused" do
    [ { refresh_token: "unknown" }, { refresh_token: "" }, {} ].each do |params|
      post "/session/refresh", params: params, as: :json

      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "sign-out ends that session and leaves the member's other session working" do
    other_device = auth_headers(@member)
    this_device = { "Authorization" => "Bearer #{access_token(@member, @session)}" }

    delete "/session", headers: this_device
    assert_response :no_content
    assert_not Session.exists?(@session.id)

    get "/user_types", headers: this_device
    assert_response :unauthorized
    post "/session/refresh", params: { refresh_token: @refresh_token }, as: :json
    assert_response :unauthorized

    get "/user_types", headers: other_device
    assert_response :success
  end

  test "sign-out needs a token, and each role signs out its own session only" do
    delete "/session"
    assert_response :unauthorized

    [ users(:member), users(:admin), users(:root) ].each do |user|
      other_device = auth_headers(user)
      this_device = auth_headers(user)

      assert_difference -> { user.sessions.count } => -1 do
        delete "/session", headers: this_device
      end
      assert_response :no_content

      get "/user_types", headers: other_device
      assert_response :success
    end
  end
end
