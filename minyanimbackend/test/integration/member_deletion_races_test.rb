require "test_helper"

# A member deleted while a request that ends the member's sessions writes the member's row: a
# deactivation, a password change, or a password chosen through a link. Each of those locks the
# member's row and then deletes the member's sessions; the deletion must take its locks in the same
# order, or the two wait for each other and the database aborts one of them. The tests hold the
# deletion after it deleted the member's sessions and before it deletes the member's row, and send the
# write meanwhile.
class MemberDeletionRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  # Holds the deletion of a member after its answers and sessions are deleted and before its own row
  # is, in the thread the test marks.
  module HoldBeforeDeletingMember
    private
      def destroy_row
        MemberDeletionRacesTest.hold(:before_deleting_member)
        super
      end
  end
  User.prepend(HoldBeforeDeletingMember)

  # Holds the current thread at this point if the test marked it, once.
  def self.hold(point)
    pause = Thread.current[point] or return
    Thread.current[point] = nil
    pause[:reached].set
    pause[:resume].wait(5)
  end

  setup do
    @root = auth_headers(users(:root))
    @admin = auth_headers(users(:admin))
    @ohel = Synagogue.create!(name: "Ohel")
    @member = User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                           password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
    @device = auth_headers(@member)
    auth_headers(@member) # a second device, whose session a password change ends
  end

  teardown do
    User.where("email LIKE '%@race.test'").destroy_all
    Synagogue.where(id: @ohel).destroy_all
    Session.delete_all
  end

  # Sends the request from its own thread, held at the point given, if any. Returns the thread, whose
  # value is the response, or the error the request raised.
  def request_in_thread(method, path, params: nil, headers: {}, hold: nil)
    pause = { reached: Concurrent::Event.new, resume: Concurrent::Event.new }
    thread = Thread.new do
      Thread.current[hold] = pause if hold
      visitor = open_session
      visitor.public_send(method, path, params: params, headers: headers, as: :json)
      visitor.response
    rescue => error
      error
    end
    [ thread, pause ]
  end

  # Holds the deletion before the member's row is deleted, sends the write, gives it a second to finish
  # (without a lock on the member's row it does; with one it waits for the deletion), and lets the
  # deletion go on. Returns both responses.
  def deletion_held_while(deletion, write)
    held, pause = request_in_thread(*deletion[0..1], **deletion[2], hold: :before_deleting_member)
    assert pause[:reached].wait(5), "the deletion did not reach the member's row"
    other, = request_in_thread(*write[0..1], **write[2])
    other.join(1)
    pause[:resume].set
    [ held.value, other.value ].map { it.is_a?(Exception) ? "#{it.class}: #{it.message}" : it }
  end

  def assert_member_gone_with_their_sessions
    assert_not User.exists?(@member.id)
    assert_equal 0, Session.where(user_id: @member.id).count
  end

  test "a member deleted by an Admin while the Admin deactivates them: the deactivation waits and finds no member" do
    deletion, write = deletion_held_while([ :delete, "/users/#{@member.id}", { headers: @admin } ],
                                          [ :put, "/users/#{@member.id}", { params: { user: { active: false } }, headers: @admin } ])

    assert_equal [ 204, 404 ], [ deletion, write ].map { it.try(:status) || it }
    assert_equal({ "error" => "User not found" }, JSON.parse(write.body))
    assert_member_gone_with_their_sessions
  end

  test "a member deleted by an Admin while they change their password: the change waits and finds no member" do
    deletion, write = deletion_held_while([ :delete, "/users/#{@member.id}", { headers: @admin } ],
                                          [ :post, "/updatePassword", { params: { current_password: PASSWORD, new_password: "a-new-choice" },
                                                                        headers: @device } ])

    assert_equal [ 204, 404 ], [ deletion, write ].map { it.try(:status) || it }
    assert_member_gone_with_their_sessions
  end

  test "a member deleted by an Admin while they choose a password through a link: the link is no longer valid" do
    token = @member.password_link_token

    deletion, write = deletion_held_while([ :delete, "/users/#{@member.id}", { headers: @admin } ],
                                          [ :post, "/setPassword", { params: { token: token, password: "a-new-choice" } } ])

    assert_equal [ 204, 422 ], [ deletion, write ].map { it.try(:status) || it }
    assert_equal({ "error" => "This link is no longer valid" }, JSON.parse(write.body))
    assert_member_gone_with_their_sessions
  end

  test "a synagogue deleted by Root while Root deactivates one of its members: the deactivation waits and finds no member" do
    @member.update!(synagogue: @ohel)

    deletion, write = deletion_held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ],
                                          [ :put, "/users/#{@member.id}", { params: { user: { active: false } }, headers: @root } ])

    assert_equal [ 204, 404 ], [ deletion, write ].map { it.try(:status) || it }
    assert_equal({ "error" => "User not found" }, JSON.parse(write.body))
    assert_not Synagogue.exists?(@ohel.id)
    assert_member_gone_with_their_sessions
  end
end
