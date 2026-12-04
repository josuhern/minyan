require "test_helper"

# Two requests that change one member's password at the same moment. The tests hold each request
# inside User#choose_password until the other arrives (or a second passes), so that without a lock
# on the member's row both would check the link or the current password before either saves.
class PasswordRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  module PauseInChoosePassword
    mattr_accessor :barrier, instance_accessor: false

    def choose_password(...)
      PauseInChoosePassword.barrier&.wait(1)
      super
    end
  end
  User.prepend(PauseInChoosePassword)

  # Holds a sign-in after it checked the password, until the test lets it go on. Only the thread the
  # test marks is held.
  module PauseAfterAuthenticate
    def authenticate(...)
      result = super
      if (pause = Thread.current[:pause_after_authenticate])
        pause[:checked].set
        pause[:resume].wait(2)
      end
      result
    end
  end
  User.prepend(PauseAfterAuthenticate)

  setup do
    @member = User.create!(name: "Ora", lastname: "Tal", email: "ora@example.com", password: PASSWORD, active: true,
                           password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
  end

  teardown do
    PauseInChoosePassword.barrier = nil
    User.where(id: @member.id).destroy_all
    Session.delete_all
  end

  # Sends every request from its own thread at once; returns their statuses, sorted.
  def concurrently(requests)
    PauseInChoosePassword.barrier = Concurrent::CyclicBarrier.new(requests.size)
    requests.map do |path, params, headers|
      Thread.new do
        visitor = open_session
        visitor.post path, params: params, headers: headers || {}, as: :json
        visitor.response.status
      end
    end.map(&:value).sort
  end

  # Signs in with the password the member has now, and holds that sign-in after the password check
  # while the block runs in another request. Returns the sign-in's response.
  def sign_in_held_during
    pause = { checked: Concurrent::Event.new, resume: Concurrent::Event.new }
    sign_in = Thread.new do
      Thread.current[:pause_after_authenticate] = pause
      visitor = open_session
      visitor.post "/authenticate", params: { email: @member.email, password: PASSWORD }, as: :json
      visitor.response
    end
    assert pause[:checked].wait(5), "the sign-in did not check the password"
    yield
    pause[:resume].set
    sign_in.value
  end

  test "a sign-in that checked the old password before a password change starts no session" do
    device = auth_headers(@member)

    sign_in = sign_in_held_during do
      changer = open_session
      changer.post "/updatePassword", params: { current_password: PASSWORD, new_password: "a-new-choice" },
                                      headers: device, as: :json
      assert_equal 204, changer.response.status
    end

    assert_equal 401, sign_in.status
    assert_equal 1, @member.sessions.count
  end

  test "a sign-in that checked the old password before a password link was used starts no session" do
    token = @member.password_link_token

    sign_in = sign_in_held_during do
      visitor = open_session
      visitor.post "/setPassword", params: { token: token, password: "a-new-choice" }, as: :json
      assert_equal 204, visitor.response.status
    end

    assert_equal 401, sign_in.status
    assert_equal 0, @member.sessions.count
  end

  test "a sign-in that checked the password before the member was deactivated starts no session" do
    admin = auth_headers(users(:admin))

    sign_in = sign_in_held_during do
      visitor = open_session
      visitor.put "/users/#{@member.id}", params: { user: { active: false } }, headers: admin, as: :json
      assert_equal 200, visitor.response.status
    end

    assert_equal 401, sign_in.status
    assert_equal 0, @member.sessions.count
  end

  test "a sign-in that checked the password before the member was deleted answers invalid credentials" do
    admin = auth_headers(users(:admin))

    sign_in = sign_in_held_during do
      visitor = open_session
      visitor.delete "/users/#{@member.id}", headers: admin
      assert_equal 204, visitor.response.status
    end

    assert_equal 401, sign_in.status
    assert_equal({ "error" => { "user_authentication" => "invalid credentials" } }, JSON.parse(sign_in.body))
    assert_not User.exists?(@member.id)
    assert_equal 0, Session.where(user_id: @member.id).count
  end

  test "a password link works once when two requests use it at the same moment" do
    token = @member.password_link_token

    statuses = concurrently([ [ "/setPassword", { token: token, password: "first-choice" } ],
                              [ "/setPassword", { token: token, password: "second-choice" } ] ])

    assert_equal [ 204, 422 ], statuses
  end

  test "of two password changes at the same moment from two sessions, only one succeeds" do
    first_device = auth_headers(@member)
    second_device = auth_headers(@member)

    statuses = concurrently([ [ "/updatePassword", { current_password: PASSWORD, new_password: "first-choice" }, first_device ],
                              [ "/updatePassword", { current_password: PASSWORD, new_password: "second-choice" }, second_device ] ])

    assert_equal [ 204, 422 ], statuses
    assert_equal 1, @member.sessions.count
  end
end
