require "test_helper"

class UsersTest < ActionDispatch::IntegrationTest
  test "public registration creates an active user with the default password and emails it" do
    assert_emails 1 do
      post "/users", params: { user: { name: "Eli", lastname: "Stern", email: "eli@example.com", phone: "+12065550107",
                                       user_type_id: user_types(:user).id, synagogue_id: synagogues(:island).id } }, as: :json
    end

    assert_response :no_content
    user = User.find_by!(email: "eli@example.com")
    assert user.active
    assert user.authenticate(User::DEFAULT_PASSWORD)
    assert_equal "Welcome to Minyanim", ActionMailer::Base.deliveries.last.subject
  end

  test "registration with a taken email is a validation error" do
    post "/users", params: { user: { name: "Ana", lastname: "Levi", email: "ana@example.com",
                                     user_type_id: user_types(:user).id, synagogue_id: synagogues(:island).id } }, as: :json

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "registration without a synagogue is a validation error" do
    post "/users", params: { user: { name: "X", lastname: "Y", email: "x@example.com", user_type_id: user_types(:user).id } }, as: :json

    assert_response :unprocessable_content
    assert_equal({ "synagogue" => [ "must exist" ] }, json)
  end

  test "show includes the user type, synagogue name and synagogue reminder message" do
    get "/users/#{users(:admin).id}", headers: auth_headers(users(:admin))

    assert_response :success
    assert_equal [ "Admin", "Beth Shalom", "Please come to minyan" ], json.values_at("user_type_name", "synagogue_name", "synagogue_message")
  end

  test "show of an unknown user is JSON null" do
    get "/users/00000000-0000-0000-0000-000000000000", headers: auth_headers(users(:root))

    assert_response :success
    assert_equal "null", response.body
  end

  test "usersByUser returns everyone for Root and the own synagogue for others" do
    get "/usersByUser", params: { user_id: users(:root).id }, headers: auth_headers(users(:root))
    assert_equal User.count, json.size

    get "/usersByUser", params: { user_id: users(:admin).id }, headers: auth_headers(users(:admin))
    assert_equal %w[ ana@example.com ben@example.com dan@example.com ], json.map { it["email"] }.sort
    assert json.all? { it.key?("user_type_name") && it.key?("synagogue_name") }
  end

  test "usersByUser for an unknown user is not found" do
    get "/usersByUser", params: { user_id: "00000000-0000-0000-0000-000000000000" }, headers: auth_headers(users(:root))

    assert_response :not_found
  end

  test "activeUsers lists only active members of the requester's synagogue" do
    get "/activeUsers", params: { user_id: users(:admin).id }, headers: auth_headers(users(:admin))

    assert_equal %w[ ana@example.com ben@example.com ], json.map { it["email"] }.sort
  end

  test "checkEmail reports whether an email is registered" do
    get "/checkEmail", params: { email: "ana@example.com" }
    assert_equal({ "exist" => true }, json)

    get "/checkEmail", params: { email: "nobody@example.com" }
    assert_equal({ "exist" => false }, json)
  end

  test "update accepts the full object the profile page sends back" do
    get "/users/#{users(:member).id}", headers: auth_headers(users(:member))
    profile = json.merge("name" => "Anna", "phone" => "+12065550111")

    put "/users/#{users(:member).id}", params: profile, headers: auth_headers(users(:member)), as: :json

    assert_response :success
    assert_equal [ "Anna", "+12065550111" ], users(:member).reload.values_at(:name, :phone)
    assert users(:member).authenticate(User::DEFAULT_PASSWORD), "password must be unchanged"
  end

  test "update to a taken email is a validation error" do
    put "/users/#{users(:member).id}", params: { email: "ben@example.com" }, headers: auth_headers(users(:member)), as: :json

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "updatePassword sets a new password" do
    post "/updatePassword", params: { id: users(:member).id, newpassword: "secret99" }, headers: auth_headers(users(:member)), as: :json

    assert_response :success
    assert users(:member).reload.authenticate("secret99")
  end

  test "forgotPassword replaces the password and emails the new one" do
    assert_emails 1 do
      post "/forgotPassword", params: { email: "ana@example.com" }, as: :json
    end

    assert_response :no_content
    mail = ActionMailer::Base.deliveries.last
    new_password = mail.text_part.body.to_s[/Your new password is: (\w+)/, 1]
    assert_equal 10, new_password.size
    assert users(:member).reload.authenticate(new_password)
    assert_not users(:member).authenticate(User::DEFAULT_PASSWORD)
  end

  test "forgotPassword for an unknown email is not found" do
    post "/forgotPassword", params: { email: "nobody@example.com" }, as: :json

    assert_response :not_found
  end

  test "destroy removes the user and their attendance" do
    assert_difference -> { User.count } => -1, -> { Minyanim.count } => -1 do
      delete "/users/#{users(:admin).id}", headers: auth_headers(users(:root))
    end

    assert_response :no_content
  end
end
