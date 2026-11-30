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
    assert_equal user_types(:user).id, user.user_type_id
    assert user.authenticate(User::DEFAULT_PASSWORD)
    assert_equal "Welcome to Minyanim", ActionMailer::Base.deliveries.last.subject
  end

  test "public registration always creates a plain User, whatever role is asked for" do
    [ {}, auth_headers(users(:member)) ].each_with_index do |headers, i|
      post "/users", params: { user: { name: "Eve", lastname: "Mal", email: "eve#{i}@example.com", active: false,
                                       user_type_id: user_types(:root).id, synagogue_id: synagogues(:island).id } },
                     headers: headers, as: :json

      assert_response :no_content
      assert_equal [ user_types(:user).id, true ], User.find_by!(email: "eve#{i}@example.com").values_at(:user_type_id, :active)
    end
  end

  test "an Admin adds users to the own synagogue only, and never as Root" do
    headers = auth_headers(users(:admin))
    new_user = { name: "Gil", lastname: "Roth", email: "gil@example.com" }

    post "/users", params: { user: new_user.merge(user_type_id: user_types(:admin).id, synagogue_id: synagogues(:beth_shalom).id) },
                   headers: headers, as: :json
    assert_response :no_content
    assert_equal user_types(:admin).id, User.find_by!(email: "gil@example.com").user_type_id

    post "/users", params: { user: new_user.merge(email: "gil2@example.com", user_type_id: user_types(:user).id,
                                                  synagogue_id: synagogues(:island).id) }, headers: headers, as: :json
    assert_response :forbidden

    post "/users", params: { user: new_user.merge(email: "gil3@example.com", user_type_id: user_types(:root).id,
                                                  synagogue_id: synagogues(:beth_shalom).id) }, headers: headers, as: :json
    assert_response :forbidden
    assert_not User.exists?(email: %w[ gil2@example.com gil3@example.com ])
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

  test "the password hash is never returned" do
    get "/users/#{users(:admin).id}", headers: auth_headers(users(:admin))
    assert_not json.key?("password_digest")

    get "/usersByUser", headers: auth_headers(users(:root))
    assert json.none? { it.key?("password_digest") }

    post "/updatePassword", params: { id: users(:admin).id, newpassword: "secret99" }, headers: auth_headers(users(:admin)), as: :json
    assert_not json.key?("password_digest")
  end

  test "members see only their own account; Admins only their synagogue's users" do
    get "/users/#{users(:admin).id}", headers: auth_headers(users(:member))
    assert_response :forbidden

    get "/users/#{users(:member).id}", headers: auth_headers(users(:admin))
    assert_response :success

    get "/users/#{users(:root).id}", headers: auth_headers(users(:admin))
    assert_response :forbidden

    %w[ /users /usersByUser ].each do |path|
      get path, headers: auth_headers(users(:member))
      assert_response :forbidden
    end
  end

  test "show of an unknown user is JSON null" do
    get "/users/00000000-0000-0000-0000-000000000000", headers: auth_headers(users(:root))

    assert_response :success
    assert_equal "null", response.body
  end

  test "usersByUser returns everyone for Root and the own synagogue for others" do
    get "/usersByUser", headers: auth_headers(users(:root))
    assert_equal User.count, json.size

    get "/usersByUser", headers: auth_headers(users(:admin))
    assert_equal %w[ ana@example.com ben@example.com dan@example.com ], json.map { it["email"] }.sort
    assert json.all? { it.key?("user_type_name") && it.key?("synagogue_name") }
  end

  test "usersByUser and activeUsers go by the token, not by a user_id from the client" do
    get "/usersByUser", params: { user_id: users(:root).id }, headers: auth_headers(users(:admin))
    assert_equal %w[ ana@example.com ben@example.com dan@example.com ], json.map { it["email"] }.sort

    get "/activeUsers", params: { user_id: users(:root).id }, headers: auth_headers(users(:member))
    assert_equal %w[ ana@example.com ben@example.com ], json.map { it["email"] }.sort
  end

  test "activeUsers lists only active members of the requester's synagogue" do
    get "/activeUsers", headers: auth_headers(users(:admin))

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

  test "nobody changes their own role, synagogue or active flag, nor the password hash" do
    member = users(:member)
    digest = member.password_digest

    put "/users/#{member.id}", params: { name: "Anna", user_type_id: user_types(:root).id, synagogue_id: synagogues(:island).id,
                                         active: false, password_digest: users(:root).password_digest },
                               headers: auth_headers(member), as: :json

    assert_response :success
    member.reload
    assert_equal [ "Anna", user_types(:user).id, synagogues(:beth_shalom).id, true, digest ],
                 member.values_at(:name, :user_type_id, :synagogue_id, :active, :password_digest)
  end

  test "an Admin manages the users of the own synagogue, but cannot make them Root or move them" do
    headers = auth_headers(users(:admin))

    put "/users/#{users(:member).id}", params: { active: false, user_type_id: user_types(:admin).id,
                                                 synagogue_id: synagogues(:island).id }, headers: headers, as: :json
    assert_response :success
    assert_equal [ false, user_types(:admin).id, synagogues(:beth_shalom).id ],
                 users(:member).reload.values_at(:active, :user_type_id, :synagogue_id)

    put "/users/#{users(:member).id}", params: { user_type_id: user_types(:root).id }, headers: headers, as: :json
    assert_response :forbidden

    put "/users/#{users(:root).id}", params: { name: "Hacked" }, headers: headers, as: :json
    assert_response :forbidden

    delete "/users/#{users(:root).id}", headers: headers
    assert_response :forbidden
  end

  test "members cannot change, delete or set the password of other users" do
    headers = auth_headers(users(:member))

    put "/users/#{users(:admin).id}", params: { name: "Hacked" }, headers: headers, as: :json
    assert_response :forbidden

    post "/updatePassword", params: { id: users(:admin).id, newpassword: "hacked99" }, headers: headers, as: :json
    assert_response :forbidden
    assert users(:admin).reload.authenticate(User::DEFAULT_PASSWORD)

    delete "/users/#{users(:admin).id}", headers: headers
    assert_response :forbidden

    delete "/users/#{users(:member).id}", headers: headers
    assert_response :forbidden
    assert User.exists?(users(:member).id)
  end

  test "an Admin can set the password of a user they manage" do
    post "/updatePassword", params: { id: users(:member).id, newpassword: "secret99" }, headers: auth_headers(users(:admin)), as: :json

    assert_response :success
    assert users(:member).reload.authenticate("secret99")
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
