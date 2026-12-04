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

  setup do
    @member = User.create!(name: "Ora", lastname: "Tal", email: "ora@example.com", password: PASSWORD, active: true,
                           password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
  end

  teardown do
    PauseInChoosePassword.barrier = nil
    @member.destroy!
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
