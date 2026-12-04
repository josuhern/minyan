require "test_helper"

# A member written into a synagogue or a user type while Root deletes it. The users table has no
# foreign keys, so only the application keeps every member with a synagogue and a user type. The
# tests hold one request at the worst moment (a member's write after its checks, or a deletion after
# it destroyed the members it found and before it deletes its row) and send the other meanwhile.
class DeletionRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  # Holds the write of a member after its validation, in the thread the test marks.
  module HoldAfterValidation
    def valid?(...)
      super.tap { DeletionRacesTest.hold(:after_validation) }
    end
  end
  User.prepend(HoldAfterValidation)

  # Holds a deletion after its dependents are destroyed and before its own row is deleted.
  module HoldBeforeDeletingRow
    private
      def destroy_row
        DeletionRacesTest.hold(:before_deleting_row)
        super
      end
  end
  Synagogue.prepend(HoldBeforeDeletingRow)
  UserType.prepend(HoldBeforeDeletingRow)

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
    @gabbai = UserType.create!(name: "Gabbai")
  end

  teardown do
    User.where("email LIKE '%@race.test'").destroy_all
    Synagogue.where(id: @ohel).destroy_all
    UserType.where(id: @gabbai).destroy_all
    Session.delete_all
  end

  # Sends the request from its own thread, held at the point given, if any. Returns the thread,
  # whose value is the response.
  def request_in_thread(method, path, params: nil, headers: {}, hold: nil)
    pause = { reached: Concurrent::Event.new, resume: Concurrent::Event.new }
    thread = Thread.new do
      Thread.current[hold] = pause if hold
      visitor = open_session
      visitor.public_send(method, path, params: params, headers: headers, as: :json)
      visitor.response
    end
    [ thread, pause ]
  end

  # Holds the first request at its point, sends the second, gives it a second to finish (without a
  # lock it does; with one it waits for the first), and lets the first go on. Returns both responses.
  def held_while(first, second)
    held, pause = request_in_thread(*first[0..1], **first[2])
    assert pause[:reached].wait(5), "the first request did not reach the point where it is held"
    other, = request_in_thread(*second[0..1], **second[2])
    other.join(1)
    pause[:resume].set
    [ held.value, other.value ]
  end

  def registration(email)
    { user: { name: "Eva", lastname: "Bar", email: email, password: "chosen-by-eva", synagogue_id: @ohel.id } }
  end

  def invitation(email)
    { user: { name: "Eva", lastname: "Bar", email: email, synagogue_id: synagogues(:beth_shalom).id, user_type_id: @gabbai.id } }
  end

  def assert_every_member_has_a_synagogue_and_a_user_type
    assert_empty User.where.missing(:synagogue).pluck(:email)
    assert_empty User.where.missing(:user_type).pluck(:email)
  end

  test "a registration held after its checks while Root deletes the synagogue: the deletion takes the new member" do
    write, deletion = held_while([ :post, "/users", { params: registration("eva@race.test"), hold: :after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 201, 204 ], [ write.status, deletion.status ]
    assert_not Synagogue.exists?(@ohel.id)
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of a synagogue held before its row is deleted: a registration into it is refused" do
    deletion, write = held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :post, "/users", { params: registration("eva@race.test") } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "synagogue" => [ "must exist" ] }, JSON.parse(write.body))
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "an invitation held after its checks while Root deletes the user type: the deletion takes the new member" do
    write, deletion = held_while([ :post, "/users", { params: invitation("eva@race.test"), headers: @admin, hold: :after_validation } ],
                                 [ :delete, "/user_types/#{@gabbai.id}", { headers: @root } ])

    assert_equal [ 204, 204 ], [ write.status, deletion.status ]
    assert_not UserType.exists?(@gabbai.id)
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of a user type held before its row is deleted: an invitation with it is refused" do
    deletion, write = held_while([ :delete, "/user_types/#{@gabbai.id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :post, "/users", { params: invitation("eva@race.test"), headers: @admin } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "user_type" => [ "must exist" ] }, JSON.parse(write.body))
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a registration held after its checks while Root deletes the User type: the deletion takes the new member" do
    user_type = user_types(:user)
    write, deletion = held_while([ :post, "/users", { params: registration("eva@race.test"), hold: :after_validation } ],
                                 [ :delete, "/user_types/#{user_type.id}", { headers: @root } ])

    assert_equal [ 201, 204 ], [ write.status, deletion.status ]
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of the User type held before its row is deleted: a registration is refused" do
    deletion, write = held_while([ :delete, "/user_types/#{user_types(:user).id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :post, "/users", { params: registration("eva@race.test") } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "user_type" => [ "must exist" ] }, JSON.parse(write.body))
    assert_not User.exists?(email: "eva@race.test")
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a member moved by Root, held after the checks, while Root deletes the synagogue: the deletion takes the member" do
    member = User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                          password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))

    write, deletion = held_while([ :put, "/users/#{member.id}", { params: { user: { synagogue_id: @ohel.id } }, headers: @root,
                                                                  hold: :after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 200, 204 ], [ write.status, deletion.status ]
    assert_not User.exists?(member.id)
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of a user type held before its row is deleted: a member is not given it" do
    member = User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                          password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))

    deletion, write = held_while([ :delete, "/user_types/#{@gabbai.id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :put, "/users/#{member.id}", { params: { user: { user_type_id: @gabbai.id } }, headers: @admin } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "user_type" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal user_types(:user).id, member.reload.user_type_id
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  # A member moved out of the synagogue or user type that is being deleted: the move, once checked,
  # keeps the member out of the deletion, or the deletion, once started, takes the member and the
  # move answers that the member is not found.
  def member_of(synagogue, user_type)
    User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                 password_set_at: Time.current, user_type: user_type, synagogue: synagogue)
  end

  test "a member moved out by Root, held after the checks, while Root deletes the synagogue: the member stays in the new one" do
    member = member_of(@ohel, user_types(:user))

    write, deletion = held_while([ :put, "/users/#{member.id}", { params: { user: { synagogue_id: synagogues(:beth_shalom).id } },
                                                                  headers: @root, hold: :after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 200, 204 ], [ write.status, deletion.status ]
    assert_not Synagogue.exists?(@ohel.id)
    assert_equal synagogues(:beth_shalom).id, member.reload.synagogue_id
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of a synagogue held before its row is deleted: a member moved out of it is not found" do
    member = member_of(@ohel, user_types(:user))

    deletion, write = held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :put, "/users/#{member.id}", { params: { user: { synagogue_id: synagogues(:beth_shalom).id } },
                                                                  headers: @root } ])

    assert_equal [ 204, 404 ], [ deletion.status, write.status ]
    assert_equal({ "error" => "User not found" }, JSON.parse(write.body))
    assert_not User.exists?(member.id)
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a member given another user type by an Admin, held after the checks, while Root deletes the old one: the member stays" do
    member = member_of(synagogues(:beth_shalom), @gabbai)

    write, deletion = held_while([ :put, "/users/#{member.id}", { params: { user: { user_type_id: user_types(:user).id } },
                                                                  headers: @admin, hold: :after_validation } ],
                                 [ :delete, "/user_types/#{@gabbai.id}", { headers: @root } ])

    assert_equal [ 200, 204 ], [ write.status, deletion.status ]
    assert_not UserType.exists?(@gabbai.id)
    assert_equal user_types(:user).id, member.reload.user_type_id
    assert_every_member_has_a_synagogue_and_a_user_type
  end

  test "a deletion of a user type held before its row is deleted: a member given another one is not found" do
    member = member_of(synagogues(:beth_shalom), @gabbai)

    deletion, write = held_while([ :delete, "/user_types/#{@gabbai.id}", { headers: @root, hold: :before_deleting_row } ],
                                 [ :put, "/users/#{member.id}", { params: { user: { user_type_id: user_types(:user).id } },
                                                                  headers: @admin } ])

    assert_equal [ 204, 404 ], [ deletion.status, write.status ]
    assert_equal({ "error" => "User not found" }, JSON.parse(write.body))
    assert_not User.exists?(member.id)
    assert_every_member_has_a_synagogue_and_a_user_type
  end
end
