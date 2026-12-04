require "test_helper"

class UsersTest < ActionDispatch::IntegrationTest
  REGISTRATION = { name: "Eli", lastname: "Stern", email: "eli@example.com", phone: "+12065550107", password: "chosen-by-eli" }.freeze

  test "public registration creates an active User with the chosen password, signs them in, and welcomes them" do
    assert_emails 1 do
      post "/users", params: { user: REGISTRATION.merge(synagogue_id: synagogues(:island).id) }, as: :json
    end

    assert_response :created
    assert_equal %w[ auth_token expires_in refresh_token ], json.keys.sort
    user = User.find_by!(email: "eli@example.com")
    assert_equal [ true, user_types(:user).id, false ], [ user.active, user.user_type_id, user.invited? ]
    assert_in_delta Time.current, user.password_set_at, 5
    assert user.authenticate("chosen-by-eli")
    assert_equal user.sessions.sole.id, JsonWebToken.decode(json["auth_token"])[:session_id]
    mail = ActionMailer::Base.deliveries.last
    assert_equal "Welcome to Minyanim", mail.subject
    assert_no_match "chosen-by-eli", mail.text_part.body.to_s

    get "/user_types", headers: { "Authorization" => "Bearer #{json['auth_token']}" }
    assert_response :success
  end

  test "public registration always creates a plain User, whatever role is asked for, also with a User's token" do
    [ {}, auth_headers(users(:member)) ].each_with_index do |headers, i|
      post "/users", params: { user: REGISTRATION.merge(email: "eve#{i}@example.com", active: false, user_type_id: user_types(:root).id,
                                                        synagogue_id: synagogues(:island).id) },
                     headers: headers, as: :json

      assert_response :created
      assert_equal [ user_types(:user).id, true ], User.find_by!(email: "eve#{i}@example.com").values_at(:user_type_id, :active)
    end
  end

  test "an Admin invites members to the own synagogue only, and never as Root" do
    headers = auth_headers(users(:admin))
    new_user = { name: "Gil", lastname: "Roth", email: "gil@example.com", password: "set-by-the-admin" }

    assert_emails 1 do
      assert_no_difference -> { Session.count - 1 } do # the Admin's own session from auth_headers
        post "/users", params: { user: new_user.merge(user_type_id: user_types(:admin).id, synagogue_id: synagogues(:beth_shalom).id) },
                       headers: headers, as: :json
      end
    end
    assert_response :no_content
    gil = User.find_by!(email: "gil@example.com")
    assert_equal [ user_types(:admin).id, true, true ], [ gil.user_type_id, gil.active, gil.invited? ]
    assert_not gil.authenticate("set-by-the-admin"), "nobody sets another member's password"
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ [ "gil@example.com" ], "You were added to Beth Shalom on Minyanim" ], [ mail.to, mail.subject ]

    post "/users", params: { user: new_user.merge(email: "gil2@example.com", user_type_id: user_types(:user).id,
                                                  synagogue_id: synagogues(:island).id) }, headers: headers, as: :json
    assert_response :forbidden

    post "/users", params: { user: new_user.merge(email: "gil3@example.com", user_type_id: user_types(:root).id,
                                                  synagogue_id: synagogues(:beth_shalom).id) }, headers: headers, as: :json
    assert_response :forbidden
    assert_not User.exists?(email: %w[ gil2@example.com gil3@example.com ])
  end

  test "Root invites members anywhere, with any role" do
    post "/users", params: { user: { name: "Noa", lastname: "Bar", email: "noa@example.com", user_type_id: user_types(:root).id,
                                     synagogue_id: synagogues(:beth_shalom).id } }, headers: auth_headers(users(:root)), as: :json

    assert_response :no_content
    noa = User.find_by!(email: "noa@example.com")
    assert_equal [ user_types(:root).id, synagogues(:beth_shalom).id, true ], [ noa.user_type_id, noa.synagogue_id, noa.invited? ]
  end

  test "an invited member cannot sign in until they use the invitation" do
    post "/users", params: { user: { name: "Gil", lastname: "Roth", email: "gil@example.com", user_type_id: user_types(:user).id,
                                     synagogue_id: synagogues(:beth_shalom).id } }, headers: auth_headers(users(:admin)), as: :json
    token = mailed_password_link_token

    post "/setPassword", params: { token: token, password: "gil's own one" }, as: :json
    assert_response :no_content

    post "/authenticate", params: { email: "gil@example.com", password: "gil's own one" }, as: :json
    assert_response :success
  end

  test "an expired or invalid token on POST /users is refused, not taken for a registration" do
    session, _refresh_token = Session.start(users(:admin))
    expired = access_token(users(:admin), session, 1.minute.ago)

    [ "Bearer #{expired}", "garbage" ].each do |header|
      assert_no_difference -> { User.count } do
        post "/users", params: { user: REGISTRATION.merge(synagogue_id: synagogues(:beth_shalom).id) },
                       headers: { "Authorization" => header }, as: :json
      end
      assert_response :unauthorized
      assert_equal({ "error" => "Not Authorized" }, json)
    end
  end

  test "registration with a taken email is a validation error" do
    post "/users", params: { user: REGISTRATION.merge(email: "ana@example.com", synagogue_id: synagogues(:island).id) }, as: :json

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "registration accepts a password of spaces only" do
    post "/users", params: { user: REGISTRATION.merge(password: " " * 8, synagogue_id: synagogues(:island).id) }, as: :json

    assert_response :created
    assert User.find_by!(email: "eli@example.com").authenticate(" " * 8)
  end

  test "registration with a blank, missing, or malformed email, or another case of a taken one, creates nothing" do
    { "" => [ "can't be blank" ], nil => [ "can't be blank" ], "   " => [ "can't be blank" ],
      "not an email 123" => [ "is invalid" ], " ANA@Example.com " => [ "has already been taken" ] }.each do |email, errors|
      assert_no_difference %w[ User.count Session.count ] do
        post "/users", params: { user: REGISTRATION.merge(email: email, synagogue_id: synagogues(:island).id) }, as: :json
      end

      assert_response :unprocessable_content
      assert_equal({ "email" => errors }, json)
    end
    assert_no_emails
  end

  test "an email over 254 characters is a validation error on every route that sets one" do
    too_long = { "email" => [ "is too long (maximum is 254 characters)" ] }
    member = users(:member)
    admin = auth_headers(users(:admin))

    [ 255, 3000 ].each do |length|
      email = "#{'a' * (length - 12)}@example.com"
      assert_no_difference %w[ User.count Synagogue.count Session.count ] do
        post "/users", params: { user: REGISTRATION.merge(email: email, synagogue_id: synagogues(:island).id) }, as: :json
        assert_response :unprocessable_content
        assert_equal too_long, json

        post "/users", params: { user: REGISTRATION.except(:password).merge(email: email, user_type_id: user_types(:user).id,
                                                                             synagogue_id: synagogues(:beth_shalom).id) },
                       headers: admin, as: :json
        assert_response :unprocessable_content
        assert_equal too_long, json

        post "/registerSynagogue", params: { synagogue: { name: "Ohel" }, user: REGISTRATION.merge(email: email) }, as: :json
        assert_response :unprocessable_content
        assert_equal too_long, json
      end

      put "/users/#{member.id}", params: { user: { email: email } }, headers: auth_headers(member), as: :json
      assert_response :unprocessable_content
      assert_equal too_long, json
      assert_equal "ana@example.com", member.reload.email
    end
    assert_no_emails

    longest = "#{'a' * 242}@example.com"
    post "/users", params: { user: REGISTRATION.merge(email: longest, synagogue_id: synagogues(:island).id) }, as: :json
    assert_response :created
    assert User.exists?(email: longest)
  end

  test "registration stores the email without the spaces around it, and signs in with it" do
    post "/users", params: { user: REGISTRATION.merge(email: " eli@example.com ", synagogue_id: synagogues(:island).id) }, as: :json
    assert_response :created
    assert User.exists?(email: "eli@example.com")

    [ "eli@example.com", " eli@example.com " ].each do |email|
      post "/authenticate", params: { email: email, password: REGISTRATION[:password] }, as: :json
      assert_response :success
    end
  end

  test "an existing account whose email is blank, malformed, or too long keeps working" do
    member = users(:member)
    [ "not an email", "#{'a' * 300}@example.com" ].each do |email|
      member.update_column(:email, email)

      post "/updatePassword", params: { current_password: PASSWORD, new_password: "a brand new one" },
                              headers: auth_headers(member), as: :json
      assert_response :no_content
      post "/updatePassword", params: { current_password: "a brand new one", new_password: PASSWORD },
                              headers: auth_headers(member), as: :json
      assert_response :no_content

      put "/users/#{member.id}", params: { user: { name: "Anna" } }, headers: auth_headers(member), as: :json
      assert_response :success
    end
  end

  test "registration without a synagogue is a validation error" do
    post "/users", params: { user: REGISTRATION }, as: :json

    assert_response :unprocessable_content
    assert_equal({ "synagogue" => [ "must exist" ] }, json)
  end

  test "registration with a password that breaks a rule creates nothing" do
    { "short12" => "is too short (minimum is 8 characters)", "123456" => "cannot be 123456",
      "ELI@example.com" => "cannot be your email", "" => "can't be blank" }.each do |password, message|
      assert_no_difference -> { User.count } do
        post "/users", params: { user: REGISTRATION.merge(password: password, synagogue_id: synagogues(:island).id) }, as: :json
      end

      assert_response :unprocessable_content
      assert_includes json["password"], message
    end
    assert_no_emails
  end

  test "a password longer than 72 bytes is refused with one message, whatever its characters" do
    too_long = [ "is too long (maximum is 72 bytes; an accented or non-Latin character takes 2 to 4)" ]
    [ "a" * 73, "א" * 37, "😀" * 19 ].each do |password|
      post "/users", params: { user: REGISTRATION.merge(password: password, synagogue_id: synagogues(:island).id) }, as: :json

      assert_response :unprocessable_content
      assert_equal({ "password" => too_long }, json)
    end

    post "/users", params: { user: REGISTRATION.merge(password: "א" * 36, synagogue_id: synagogues(:island).id) }, as: :json
    assert_response :created
  end

  test "show includes the user type, synagogue name and synagogue reminder message" do
    get "/users/#{users(:admin).id}", headers: auth_headers(users(:admin))

    assert_response :success
    assert_equal [ "Admin", "Beth Shalom", "Please come to minyan", false ],
                 json.values_at("user_type_name", "synagogue_name", "synagogue_message", "invited")
  end

  test "every user in a response says whether they are invited" do
    get "/users/#{users(:invited).id}", headers: auth_headers(users(:admin))
    assert_equal true, json["invited"]

    get "/usersByUser", headers: auth_headers(users(:admin))
    assert_equal({ "ana@example.com" => false, "ben@example.com" => false, "dan@example.com" => false,
                   "ira@example.com" => true, "lea@example.com" => true }, json.to_h { [ it["email"], it["invited"] ] })

    put "/users/#{users(:invited).id}", params: { name: "Ira B" }, headers: auth_headers(users(:admin)), as: :json
    assert_equal true, json["invited"]
  end

  test "no response contains the password hash or the password state" do
    hidden = %w[ password_digest password_set_at password_link_sent_at ]
    responses = []

    get "/users/#{users(:admin).id}", headers: auth_headers(users(:admin))
    responses << json
    get "/usersByUser", headers: auth_headers(users(:root))
    responses.concat(json)
    get "/users", headers: auth_headers(users(:root))
    responses.concat(json)
    get "/activeUsers", headers: auth_headers(users(:member))
    responses.concat(json)
    put "/users/#{users(:member).id}", params: { name: "Anna" }, headers: auth_headers(users(:member)), as: :json
    responses << json
    post "/authenticate", params: { email: "ana@example.com", password: PASSWORD }, as: :json
    responses << json
    post "/users", params: { user: REGISTRATION.merge(synagogue_id: synagogues(:island).id) }, as: :json
    responses << json
    post "/registerSynagogue", params: { synagogue: { name: "Ohel" }, user: REGISTRATION.merge(email: "eli2@example.com") }, as: :json
    responses << json << json["synagogue"]

    responses.each { |body| assert_empty hidden & body.keys, body.inspect }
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
    assert_equal %w[ ana@example.com ben@example.com dan@example.com ira@example.com lea@example.com ], json.map { it["email"] }.sort
    assert json.all? { it.key?("user_type_name") && it.key?("synagogue_name") }
  end

  test "usersByUser and activeUsers go by the token, not by a user_id from the client" do
    get "/usersByUser", params: { user_id: users(:root).id }, headers: auth_headers(users(:admin))
    assert_equal %w[ ana@example.com ben@example.com dan@example.com ira@example.com lea@example.com ], json.map { it["email"] }.sort

    get "/activeUsers", params: { user_id: users(:root).id }, headers: auth_headers(users(:member))
    assert_equal %w[ ana@example.com ben@example.com ira@example.com lea@example.com ], json.map { it["email"] }.sort
  end

  test "activeUsers lists only active members of the requester's synagogue" do
    get "/activeUsers", headers: auth_headers(users(:admin))

    assert_equal %w[ ana@example.com ben@example.com ira@example.com lea@example.com ], json.map { it["email"] }.sort
  end

  test "checkEmail no longer exists" do
    get "/checkEmail", params: { email: "ana@example.com" }

    assert_response :not_found
  end

  test "update accepts the full object the profile page sends back" do
    get "/users/#{users(:member).id}", headers: auth_headers(users(:member))
    profile = json.merge("name" => "Anna", "phone" => "+12065550111")

    put "/users/#{users(:member).id}", params: profile, headers: auth_headers(users(:member)), as: :json

    assert_response :success
    assert_equal [ "Anna", "+12065550111" ], users(:member).reload.values_at(:name, :phone)
    assert users(:member).authenticate(PASSWORD), "password must be unchanged"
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

  test "members cannot change or delete other users" do
    headers = auth_headers(users(:member))

    put "/users/#{users(:admin).id}", params: { name: "Hacked" }, headers: headers, as: :json
    assert_response :forbidden

    delete "/users/#{users(:admin).id}", headers: headers
    assert_response :forbidden

    delete "/users/#{users(:member).id}", headers: headers
    assert_response :forbidden
    assert User.exists?(users(:member).id)
  end

  test "update to a taken email is a validation error" do
    put "/users/#{users(:member).id}", params: { email: "ben@example.com" }, headers: auth_headers(users(:member)), as: :json

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "an email that changes follows the rules of a new account's email" do
    member = users(:member)
    headers = auth_headers(member)
    { "" => [ "can't be blank" ], nil => [ "can't be blank" ], "   " => [ "can't be blank" ],
      "not an email 123" => [ "is invalid" ], " BEN@Example.com " => [ "has already been taken" ] }.each do |email, errors|
      put "/users/#{member.id}", params: { name: "Anna", email: email }, headers: headers, as: :json

      assert_response :unprocessable_content
      assert_equal({ "email" => errors }, json)
      assert_equal [ "Ana", "ana@example.com" ], member.reload.values_at(:name, :email)
    end

    put "/users/#{member.id}", params: { email: "  anna@example.com " }, headers: headers, as: :json
    assert_response :success
    assert_equal "anna@example.com", member.reload.email
  end

  test "an Admin cannot give a member a blank or taken email either" do
    put "/users/#{users(:member).id}", params: { email: "" }, headers: auth_headers(users(:admin)), as: :json
    assert_response :unprocessable_content
    assert_equal({ "email" => [ "can't be blank" ] }, json)

    put "/users/#{users(:member).id}", params: { email: "Ben@example.com" }, headers: auth_headers(users(:admin)), as: :json
    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "an existing malformed email sent back unchanged with the whole profile is kept" do
    member = users(:member)
    member.update_column(:email, " Not An Email ")
    headers = auth_headers(member)
    get "/users/#{member.id}", headers: headers

    put "/users/#{member.id}", params: json.merge("name" => "Anna"), headers: headers, as: :json

    assert_response :success
    assert_equal [ "Anna", " Not An Email " ], member.reload.values_at(:name, :email)
  end

  test "an email with a space or an invisible character that is not ASCII is invalid, new or changed" do
    [ "eli\u00A0@example.com", "eli@exa\u200Bmple.com", "\u2003eli@example.com", "eli@example.com\uFEFF",
      "eli\u3164@example.com", "eli@example\u2028.com" ].each do |email|
      post "/users", params: { user: REGISTRATION.merge(email: email, synagogue_id: synagogues(:island).id) }, as: :json
      assert_response :unprocessable_content
      assert_equal({ "email" => [ "is invalid" ] }, json)

      put "/users/#{users(:member).id}", params: { email: email }, headers: auth_headers(users(:member)), as: :json
      assert_response :unprocessable_content
      assert_equal({ "email" => [ "is invalid" ] }, json)
    end
    assert_equal "ana@example.com", users(:member).reload.email
  end

  test "an email of another script is valid" do
    post "/users", params: { user: REGISTRATION.merge(email: "אלי@דוגמה.ישראל", synagogue_id: synagogues(:island).id) }, as: :json

    assert_response :created
  end

  test "destroy removes the user and their attendance" do
    assert_difference -> { User.count } => -1, -> { Minyanim.count } => -1 do
      delete "/users/#{users(:admin).id}", headers: auth_headers(users(:root))
    end

    assert_response :no_content
  end
end
