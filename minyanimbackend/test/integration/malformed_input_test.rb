require "test_helper"

# Input no form sends (an email that is an object, a NUL byte in a password or an email) is refused
# like any other bad input, never with a server error.
class MalformedInputTest < ActionDispatch::IntegrationTest
  WITH_NUL = "pass\u0000word1".freeze
  REFUSED_SIGN_IN = { "error" => { "user_authentication" => "invalid credentials" } }.freeze

  test "sign-in refuses an email that is not a string or holds a NUL byte, as invalid credentials" do
    [ { "a" => "b" }, [ "ana@example.com" ], "ana\u0000@example.com" ].each do |email|
      post "/authenticate", params: { email: email, password: PASSWORD }, as: :json

      assert_response :unauthorized
      assert_equal REFUSED_SIGN_IN, json
    end
  end

  test "sign-in refuses a password with a NUL byte the same way for a known and an unknown email" do
    [ "ana@example.com", "nobody@example.com" ].each do |email|
      post "/authenticate", params: { email: email, password: WITH_NUL }, as: :json

      assert_response :unauthorized
      assert_equal REFUSED_SIGN_IN, json
    end
  end

  test "forgotPassword answers 204 and sends nothing for an email that is not a string or holds a NUL byte" do
    assert_no_emails do
      [ { "a" => "b" }, [ "ana@example.com" ], "ana\u0000@example.com" ].each do |email|
        post "/forgotPassword", params: { email: email }, as: :json

        assert_response :no_content
      end
    end
  end

  test "a password with a NUL byte is a validation error on every route that sets one" do
    post "/forgotPassword", params: { email: "ana@example.com" }, as: :json
    token = mailed_password_link_token
    post "/setPassword", params: { token: token, password: WITH_NUL }, as: :json
    assert_response :unprocessable_content
    assert_equal({ "password" => [ "cannot contain a null character" ] }, json)

    assert_no_difference %w[ User.count Synagogue.count ] do
      post "/users", params: { user: { name: "Eli", lastname: "Stern", email: "eli@example.com", password: WITH_NUL,
                                       synagogue_id: synagogues(:island).id } }, as: :json
      assert_response :unprocessable_content
      assert_equal({ "password" => [ "cannot contain a null character" ] }, json)

      post "/registerSynagogue", params: { synagogue: { name: "Ohel" },
                                           user: { name: "Eli", lastname: "Stern", email: "eli@example.com", password: WITH_NUL } }, as: :json
      assert_response :unprocessable_content
      assert_equal({ "password" => [ "cannot contain a null character" ] }, json)
    end

    headers = auth_headers(users(:member))
    post "/updatePassword", params: { current_password: PASSWORD, new_password: WITH_NUL }, headers: headers, as: :json
    assert_response :unprocessable_content
    assert_equal({ "password" => [ "cannot contain a null character" ] }, json)

    assert users(:member).reload.authenticate(PASSWORD)
    post "/setPassword", params: { token: token, password: "a good one" }, as: :json
    assert_response :no_content
  end

  test "a current password with a NUL byte is incorrect" do
    post "/updatePassword", params: { current_password: WITH_NUL, new_password: "a good one" },
                            headers: auth_headers(users(:member)), as: :json

    assert_response :unprocessable_content
    assert_equal({ "current_password" => [ "is incorrect" ] }, json)
  end

  test "a NUL byte in any other text field is a validation error, never a server error" do
    nul = "Eli\u0000"
    registration = { name: "Eli", lastname: "Stern", email: "eli@example.com", password: "chosen-by-eli",
                     synagogue_id: synagogues(:island).id }

    assert_no_difference %w[ User.count Synagogue.count Session.count ] do
      post "/users", params: { user: registration.merge(name: nul, lastname: nul) }, as: :json
      assert_response :unprocessable_content
      assert_equal({ "name" => [ "cannot contain a null character" ], "lastname" => [ "cannot contain a null character" ] }, json)

      post "/registerSynagogue", params: { synagogue: { name: nul }, user: registration.except(:synagogue_id) }, as: :json
      assert_response :unprocessable_content
      assert_equal({ "name" => [ "cannot contain a null character" ] }, json)

      post "/registerSynagogue", params: { synagogue: { name: "Ohel" }, user: registration.except(:synagogue_id).merge(name: nul) },
                                 as: :json
      assert_response :unprocessable_content
      assert_equal({ "name" => [ "cannot contain a null character" ] }, json)
    end

    member = users(:member)
    put "/users/#{member.id}", params: { name: nul }, headers: auth_headers(member), as: :json
    assert_response :unprocessable_content
    assert_equal({ "name" => [ "cannot contain a null character" ] }, json)

    put "/users/#{member.id}", params: { email: "ana\u0000@example.com" }, headers: auth_headers(member), as: :json
    assert_response :unprocessable_content
    assert_equal({ "email" => [ "cannot contain a null character" ] }, json)
    assert_equal [ "Ana", "ana@example.com" ], member.reload.values_at(:name, :email)

    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { synagogue: { message: nul } },
                                                     headers: auth_headers(users(:admin)), as: :json
    assert_response :unprocessable_content
    assert_equal({ "message" => [ "cannot contain a null character" ] }, json)
  end

  test "a NUL byte in a user type's name is a validation error, never a server error" do
    root = auth_headers(users(:root))
    user_type = user_types(:user)

    assert_no_difference "UserType.count" do
      post "/user_types", params: { user_type: { name: "X\u0000" } }, headers: root, as: :json
      assert_response :unprocessable_content
      assert_equal({ "name" => [ "cannot contain a null character" ] }, json)
    end

    put "/user_types/#{user_type.id}", params: { user_type: { name: "User\u0000" } }, headers: root, as: :json
    assert_response :unprocessable_content
    assert_equal({ "name" => [ "cannot contain a null character" ] }, json)
    assert_equal UserType::USER, user_type.reload.name

    post "/user_types", params: { user_type: { name: UserType::ADMIN } }, headers: root, as: :json
    assert_response :unprocessable_content
    assert_equal({ "name" => [ "has already been taken" ] }, json)
  end

  test "a user type's name over 255 characters is a validation error, never a server error" do
    root = auth_headers(users(:root))
    # Random letters and digits do not compress: 3,000 of them do not fit the unique index on the name.
    too_long = Array.new(3000) { [ *"a".."z", *"A".."Z", *"0".."9" ].sample }.join
    error = { "name" => [ "is too long (maximum is 255 characters)" ] }

    assert_no_difference "UserType.count" do
      post "/user_types", params: { user_type: { name: too_long } }, headers: root, as: :json
      assert_response :unprocessable_content
      assert_equal error, json
    end

    post "/user_types", params: { user_type: { name: "x" * 256 } }, headers: root, as: :json
    assert_response :unprocessable_content
    assert_equal error, json

    put "/user_types/#{user_types(:user).id}", params: { user_type: { name: too_long } }, headers: root, as: :json
    assert_response :unprocessable_content
    assert_equal error, json
    assert_equal UserType::USER, user_types(:user).reload.name

    post "/user_types", params: { user_type: { name: "x" * 255 } }, headers: root, as: :json
    assert_response :created
  end

  test "a user type that already has a name over 255 characters keeps it" do
    long_name = "x" * 300
    user_type = UserType.create!(name: "Gabbai")
    user_type.update_column(:name, long_name)

    put "/user_types/#{user_type.id}", params: { user_type: { name: long_name } }, headers: auth_headers(users(:root)), as: :json
    assert_response :success
    assert_equal long_name, user_type.reload.name
  end
end
