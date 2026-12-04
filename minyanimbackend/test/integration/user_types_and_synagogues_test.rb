require "test_helper"

class UserTypesAndSynagoguesTest < ActionDispatch::IntegrationTest
  test "default and admin user types are public" do
    get "/defaultUserType"
    assert_equal "User", json["name"]

    get "/adminUserType"
    assert_equal "Admin", json["name"]
  end

  test "user type CRUD with unique names" do
    headers = auth_headers(users(:root))

    post "/user_types", params: { user_type: { name: "Gabbai" } }, headers: headers, as: :json
    assert_response :created
    id = json["id"]

    post "/user_types", params: { user_type: { name: "Gabbai" } }, headers: headers, as: :json
    assert_response :unprocessable_content
    assert_equal({ "name" => [ "has already been taken" ] }, json)

    put "/user_types/#{id}", params: { name: "Gabbai2" }, headers: headers, as: :json
    assert_equal "Gabbai2", json["name"]

    delete "/user_types/#{id}", headers: headers
    assert_response :no_content
  end

  test "only Root changes user types; everyone signed in can read them" do
    headers = auth_headers(users(:admin))

    get "/user_types", headers: headers
    assert_response :success

    post "/user_types", params: { user_type: { name: "Gabbai" } }, headers: headers, as: :json
    assert_response :forbidden

    put "/user_types/#{user_types(:user).id}", params: { name: "Renamed" }, headers: headers, as: :json
    assert_response :forbidden

    delete "/user_types/#{user_types(:user).id}", headers: headers
    assert_response :forbidden
    assert_equal "User", user_types(:user).reload.name
  end

  test "synagogues can be listed and shown without a token" do
    get "/synagogues"
    assert_equal [ "Beth Shalom", "Island Synagogue" ], json.map { it["name"] }.sort

    get "/synagogues/#{synagogues(:island).id}"
    assert_equal "Island Synagogue", json["name"]
  end

  test "only Root creates a bare synagogue" do
    params = { synagogue: { name: "New", address: "2 Main St", phone: "+1", message: "Come" } }

    post "/synagogues", params: params, as: :json
    assert_response :unauthorized

    post "/synagogues", params: params, headers: auth_headers(users(:admin)), as: :json
    assert_response :forbidden

    post "/synagogues", params: params, headers: auth_headers(users(:root)), as: :json
    assert_response :created
    assert_equal "/synagogues/#{json['id']}", URI(response.location).path
  end

  test "registerSynagogue creates a synagogue and its Admin together, without a token, and signs the Admin in" do
    assert_emails 1 do
      post "/registerSynagogue", params: { synagogue: { name: "Ohel", address: "3 Main St" },
                                           user: { name: "Eli", lastname: "Stern", email: "eli@example.com",
                                                   user_type_id: user_types(:root).id, password: "chosen-by-eli" } }, as: :json
    end

    assert_response :created
    assert_equal %w[ auth_token expires_in refresh_token synagogue ], json.keys.sort
    assert_equal "Ohel", json["synagogue"]["name"]
    admin = User.find_by!(email: "eli@example.com")
    assert_equal [ json["synagogue"]["id"], user_types(:admin).id, true ], admin.values_at(:synagogue_id, :user_type_id, :active)
    assert admin.authenticate("chosen-by-eli")
    assert_not admin.invited?
    assert_equal admin.sessions.sole.id, JsonWebToken.decode(json["auth_token"])[:session_id]
    assert_equal "Welcome to Minyanim", ActionMailer::Base.deliveries.last.subject

    get "/users/#{admin.id}", headers: { "Authorization" => "Bearer #{json['auth_token']}" }
    assert_equal "Admin", json["user_type_name"]
  end

  test "registerSynagogue with a taken, blank or malformed email or a bad password creates nothing" do
    [ [ { email: "ana@example.com", password: "long-enough" }, { "email" => [ "has already been taken" ] } ],
      [ { email: "new@example.com", password: "short" }, { "password" => [ "is too short (minimum is 8 characters)" ] } ],
      [ { email: "new@example.com" }, { "password" => [ "can't be blank" ] } ],
      [ { email: "", password: "long-enough" }, { "email" => [ "can't be blank" ] } ],
      [ { email: "not an email 123", password: "long-enough" }, { "email" => [ "is invalid" ] } ],
      [ { email: "Ana@Example.com", password: "long-enough" }, { "email" => [ "has already been taken" ] } ] ].each do |user, errors|
      assert_no_difference %w[ Synagogue.count User.count Session.count ] do
        post "/registerSynagogue", params: { synagogue: { name: "Ohel" }, user: { name: "Ana", lastname: "Levi", **user } }, as: :json
      end

      assert_response :unprocessable_content
      assert_equal errors, json
    end
    assert_no_emails
  end

  test "synagogue update and destroy need a token" do
    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { message: "New text" }, as: :json
    assert_response :unauthorized

    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { message: "New text" }, headers: auth_headers(users(:admin)), as: :json
    assert_equal "New text", json["message"]

    put "/synagogues/#{synagogues(:island).id}", params: { message: "Hijacked" }, headers: auth_headers(users(:admin)), as: :json
    assert_response :forbidden

    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { message: "Hijacked" }, headers: auth_headers(users(:member)), as: :json
    assert_response :forbidden

    delete "/synagogues/#{synagogues(:beth_shalom).id}", headers: auth_headers(users(:admin))
    assert_response :forbidden

    assert_difference -> { User.count } => -5 do
      delete "/synagogues/#{synagogues(:beth_shalom).id}", headers: auth_headers(users(:root))
    end
  end
end
