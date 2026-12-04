require "test_helper"

class PasswordsTest < ActionDispatch::IntegrationTest
  NEW_PASSWORD = "a brand new one".freeze

  def forgot_password(email)
    post "/forgotPassword", params: { email: email }, as: :json
  end

  def set_password(token, password = NEW_PASSWORD)
    post "/setPassword", params: { token: token, password: password }, as: :json
  end

  def assert_link_refused
    assert_response :unprocessable_content
    assert_equal({ "error" => "This link is no longer valid" }, json)
  end

  # POST /forgotPassword

  test "forgotPassword mails a link valid 2 hours to an active member who chose a password" do
    assert_emails 1 do
      forgot_password("ana@example.com")
    end

    assert_response :no_content
    assert_equal "", response.body
    mail = ActionMailer::Base.deliveries.last
    assert_equal [ [ "ana@example.com" ], "Choose a new password for Minyanim" ], [ mail.to, mail.subject ]
    assert users(:member).reload.authenticate(PASSWORD), "the password is unchanged until the link is used"
  end

  test "forgotPassword answers the same and sends nothing for an unknown email and an inactive member" do
    forgot_password("ana@example.com")
    known = [ response.status, response.body ]

    [ "nobody@example.com", "dan@example.com", "" ].each do |email|
      assert_no_emails do
        forgot_password(email)
      end
      assert_equal known, [ response.status, response.body ]
    end
  end

  test "forgotPassword finds the account whatever the case of the email" do
    users(:member).update_column(:email, "Ana.Levi@Example.com")

    assert_emails 1 do
      forgot_password(" ana.levi@example.com ")
    end
    assert_equal [ "Ana.Levi@Example.com" ], ActionMailer::Base.deliveries.last.to
  end

  test "the eleventh forgotPassword request within 3 minutes is refused, counted apart from sign-in" do
    10.times do
      post "/authenticate", params: { email: "ana@example.com", password: "wrong-one" }, as: :json
    end
    10.times do
      forgot_password("nobody@example.com")
      assert_response :no_content
    end

    forgot_password("ana@example.com")
    assert_response :too_many_requests
    assert_equal({ "error" => "Too many attempts" }, json)
  end

  # POST /setPassword

  test "a password link sets the password, stamps it, and ends every session of the member" do
    member = users(:member)
    headers = auth_headers(member)
    _session, refresh_token = Session.start(member)
    forgot_password("ana@example.com")

    set_password(mailed_password_link_token)

    assert_response :no_content
    member.reload
    assert member.authenticate(NEW_PASSWORD)
    assert_in_delta Time.current, member.password_set_at, 5
    assert_equal 0, member.sessions.count
    get "/user_types", headers: headers
    assert_response :unauthorized
    post "/session/refresh", params: { refresh_token: refresh_token }, as: :json
    assert_response :unauthorized
  end

  test "a password link works once" do
    forgot_password("ana@example.com")
    token = mailed_password_link_token

    set_password(token)
    assert_response :no_content

    set_password(token, "yet another one")
    assert_link_refused
    assert users(:member).reload.authenticate(NEW_PASSWORD)
  end

  test "a newer link cancels the older" do
    forgot_password("ana@example.com")
    older = mailed_password_link_token
    travel 1.second
    forgot_password("ana@example.com")
    newer = mailed_password_link_token

    set_password(older)
    assert_link_refused

    set_password(newer)
    assert_response :no_content
  end

  test "changing a member's email cancels the links already mailed to the old address" do
    post "/users", params: { user: { name: "Wes", lastname: "Ray", email: "wrong@example.com", phone: "+12065550109",
                                     synagogue_id: synagogues(:beth_shalom).id, user_type_id: user_types(:user).id } },
                   headers: auth_headers(users(:admin)), as: :json
    assert_response :no_content
    invitation = mailed_password_link_token
    invited = User.find_by!(email: "wrong@example.com")

    put "/users/#{invited.id}", params: { user: { email: "right@example.com" } }, headers: auth_headers(users(:admin)), as: :json
    assert_response :success

    set_password(invitation)
    assert_link_refused
    assert invited.reload.invited?

    post "/users/#{invited.id}/password_link", headers: auth_headers(users(:admin))
    assert_equal [ "right@example.com" ], ActionMailer::Base.deliveries.last.to
    set_password(mailed_password_link_token)
    assert_response :no_content
  end

  test "a reset link is refused after 2 hours" do
    forgot_password("ana@example.com")
    token = mailed_password_link_token

    travel 2.hours + 1.second do
      set_password(token)
      assert_link_refused
    end
  end

  test "an invitation works for 7 days and is refused after" do
    post "/users/#{users(:invited).id}/password_link", headers: auth_headers(users(:admin))
    token = mailed_password_link_token

    travel 7.days + 1.second do
      set_password(token)
      assert_link_refused
    end
    travel 7.days - 1.minute do
      set_password(token)
      assert_response :no_content
      assert_not users(:invited).reload.invited?
    end
  end

  test "a member whose invitation expired gets a working link from forgotPassword" do
    post "/users/#{users(:invited).id}/password_link", headers: auth_headers(users(:admin))

    travel 8.days do
      assert_emails 1 do
        forgot_password("ira@example.com")
      end
      set_password(mailed_password_link_token)
      assert_response :no_content

      post "/authenticate", params: { email: "ira@example.com", password: NEW_PASSWORD }, as: :json
      assert_response :success
    end
  end

  test "an unknown token, a missing token, and the link of an inactive member are refused the same way" do
    [ "unknown", "", nil, { "a" => "b" }, 12 ].each do |token|
      set_password(token)
      assert_link_refused
    end

    forgot_password("ana@example.com")
    token = mailed_password_link_token
    users(:member).update!(active: false)
    set_password(token)
    assert_link_refused
  end

  test "a password that breaks a rule is refused and the link stays usable" do
    forgot_password("ana@example.com")
    token = mailed_password_link_token

    { "short12" => "is too short (minimum is 8 characters)", User::INITIAL_PASSWORD => "cannot be 123456",
      "ANA@example.com" => "cannot be your email", "" => "can't be blank", 12345678 => "can't be blank" }.each do |password, message|
      set_password(token, password)
      assert_response :unprocessable_content
      assert_includes json["password"], message
    end
    assert users(:member).reload.authenticate(PASSWORD)

    set_password(token)
    assert_response :no_content
  end

  test "a password of spaces only is a password like any other" do
    forgot_password("ana@example.com")

    set_password(mailed_password_link_token, " " * 8)

    assert_response :no_content
    assert users(:member).reload.authenticate(" " * 8)
  end

  # POST /updatePassword

  test "updatePassword changes the own password, keeps the current session and ends the others" do
    member = users(:member)
    other_device = auth_headers(member)
    this_device = auth_headers(member)

    post "/updatePassword", params: { current_password: PASSWORD, new_password: NEW_PASSWORD }, headers: this_device, as: :json

    assert_response :no_content
    assert member.reload.authenticate(NEW_PASSWORD)
    assert_equal 1, member.sessions.count
    get "/user_types", headers: this_device
    assert_response :success
    get "/user_types", headers: other_device
    assert_response :unauthorized
  end

  test "updatePassword always changes the caller's own password, whatever id is sent" do
    [ users(:member), users(:admin), users(:root) ].each do |user|
      post "/updatePassword", params: { id: users(:inactive).id, current_password: PASSWORD, new_password: NEW_PASSWORD },
                              headers: auth_headers(user), as: :json

      assert_response :no_content
      assert user.reload.authenticate(NEW_PASSWORD)
    end
    assert users(:inactive).reload.authenticate(PASSWORD)
  end

  test "updatePassword with a wrong current password changes nothing" do
    headers = auth_headers(users(:member))
    other_device = auth_headers(users(:member))

    post "/updatePassword", params: { current_password: "not-mine-1", new_password: NEW_PASSWORD }, headers: headers, as: :json

    assert_response :unprocessable_content
    assert_equal({ "current_password" => [ "is incorrect" ] }, json)
    assert users(:member).reload.authenticate(PASSWORD)
    get "/user_types", headers: other_device
    assert_response :success
  end

  test "updatePassword refuses a password that breaks a rule" do
    headers = auth_headers(users(:member))

    { "short12" => "is too short (minimum is 8 characters)", "ana@example.com" => "cannot be your email" }.each do |password, message|
      post "/updatePassword", params: { current_password: PASSWORD, new_password: password }, headers: headers, as: :json

      assert_response :unprocessable_content
      assert_includes json["password"], message
    end
    assert users(:member).reload.authenticate(PASSWORD)
  end

  test "updatePassword needs a token" do
    post "/updatePassword", params: { current_password: PASSWORD, new_password: NEW_PASSWORD }, as: :json

    assert_response :unauthorized
  end

  # POST /users/:id/password_link

  test "an Admin sends a reset link to a member of its synagogue, who keeps password and sessions until it is used" do
    member = users(:member)
    member_device = auth_headers(member)

    assert_emails 1 do
      post "/users/#{member.id}/password_link", headers: auth_headers(users(:admin))
    end

    assert_response :no_content
    assert_equal "Choose a new password for Minyanim", ActionMailer::Base.deliveries.last.subject
    assert member.reload.authenticate(PASSWORD)
    get "/user_types", headers: member_device
    assert_response :success

    set_password(mailed_password_link_token)
    assert_response :no_content
  end

  test "an invited member gets the invitation again" do
    post "/users/#{users(:invited).id}/password_link", headers: auth_headers(users(:admin))

    assert_response :no_content
    assert_equal "You were added to Beth Shalom on Minyanim", ActionMailer::Base.deliveries.last.subject
  end

  test "an Admin sends a link to itself; Root to anyone" do
    post "/users/#{users(:admin).id}/password_link", headers: auth_headers(users(:admin))
    assert_response :no_content

    [ users(:root), users(:admin), users(:member) ].each do |user|
      post "/users/#{user.id}/password_link", headers: auth_headers(users(:root))
      assert_response :no_content
    end
  end

  test "password links are refused to Users, to Admins for a Root or another synagogue, and without a token" do
    post "/users/#{users(:member).id}/password_link"
    assert_response :unauthorized

    island_member = User.create!(name: "Zoe", lastname: "Bar", email: "zoe@example.com", password: PASSWORD, active: true,
                                 user_type: user_types(:user), synagogue: synagogues(:island), password_set_at: Time.current)
    beth_shalom_root = User.create!(name: "Rae", lastname: "Bar", email: "rae@example.com", password: PASSWORD, active: true,
                                    user_type: user_types(:root), synagogue: synagogues(:beth_shalom), password_set_at: Time.current)

    assert_no_emails do
      [ [ users(:member), users(:member) ], [ users(:member), users(:admin) ], [ users(:admin), users(:root) ],
        [ users(:admin), island_member ], [ users(:admin), beth_shalom_root ] ].each do |caller, target|
        post "/users/#{target.id}/password_link", headers: auth_headers(caller)
        assert_response :forbidden
      end
    end
    assert_nil users(:root).reload.password_link_sent_at
    assert_nil island_member.reload.password_link_sent_at
  end

  test "a password link for an unknown or inactive member is refused" do
    post "/users/00000000-0000-0000-0000-000000000000/password_link", headers: auth_headers(users(:root))
    assert_response :not_found
    assert_equal({ "error" => "User not found" }, json)

    assert_no_emails do
      post "/users/#{users(:inactive).id}/password_link", headers: auth_headers(users(:admin))
    end
    assert_response :unprocessable_content
    assert_equal({ "error" => "User is not active" }, json)
  end

  test "a password link for a member without a usable email is refused and sends nothing" do
    [ nil, "", "not an email" ].each do |email|
      users(:member).update_column(:email, email)

      assert_no_emails do
        post "/users/#{users(:member).id}/password_link", headers: auth_headers(users(:admin))
      end
      assert_response :unprocessable_content
      assert_equal({ "error" => "User has no valid email" }, json)
    end
    assert_nil users(:member).reload.password_link_sent_at
  end
end
