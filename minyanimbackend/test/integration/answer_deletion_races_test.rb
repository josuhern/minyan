require "test_helper"

# An answer sent while its service or its member is deleted. The minyanims table has no foreign keys,
# so only the application keeps every answer with a service and a member. The tests hold one request
# at the worst moment (an answer after its checks, or a deletion after it destroyed the answers it
# found and before it deletes its row) and send the other meanwhile.
class AnswerDeletionRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  # Holds an answer after its validation, in the thread the test marks.
  module HoldAfterValidation
    def valid?(...)
      super.tap { AnswerDeletionRacesTest.hold(:answer_after_validation) }
    end
  end
  Minyanim.prepend(HoldAfterValidation)

  # Holds a deletion after its answers are destroyed and before its own row is deleted.
  module HoldBeforeDeletingRow
    private
      def destroy_row
        AnswerDeletionRacesTest.hold(:answered_row_before_deleting)
        super
      end
  end
  Pray.prepend(HoldBeforeDeletingRow)
  User.prepend(HoldBeforeDeletingRow)

  # Holds the current thread at this point if the test marked it, once.
  def self.hold(point)
    pause = Thread.current[point] or return
    Thread.current[point] = nil
    pause[:reached].set
    pause[:resume].wait(5)
  end

  setup do
    @admin = auth_headers(users(:admin))
    @member = User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                           password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
    @device = auth_headers(@member)
    @pray = Pray.create!(synagogue: synagogues(:beth_shalom), name: "Mincha", date: 1.day.from_now)
    # Another member's answer, which the deletion of the service finds and destroys.
    Minyanim.create!(user: users(:member), pray: @pray, status: 1)
  end

  teardown do
    Minyanim.where(pray_id: @pray.id).or(Minyanim.where(user_id: @member.id)).delete_all
    Pray.where(id: @pray).destroy_all
    User.where("email LIKE '%@race.test'").destroy_all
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

  def answer = { params: { minyanim: { user_id: @member.id, pray_id: @pray.id, status: 2 } }, headers: @device }

  def assert_every_answer_has_a_service_and_a_member
    assert_empty Minyanim.where.missing(:pray).pluck(:id)
    assert_empty Minyanim.where.missing(:user).pluck(:id)
  end

  test "an answer held after its checks while an Admin deletes the service: the deletion takes the answer" do
    write, deletion = held_while([ :post, "/minyanims", { **answer, hold: :answer_after_validation } ],
                                 [ :delete, "/prays/#{@pray.id}", { headers: @admin } ])

    assert_equal [ 201, 204 ], [ write.status, deletion.status ]
    assert_not Pray.exists?(@pray.id)
    assert_equal 0, Minyanim.where(pray_id: @pray.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  test "a deletion of a service held before its row is deleted: an answer to it is refused" do
    deletion, write = held_while([ :delete, "/prays/#{@pray.id}", { headers: @admin, hold: :answered_row_before_deleting } ],
                                 [ :post, "/minyanims", answer ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "pray" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal 0, Minyanim.where(pray_id: @pray.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  test "an answer held after its checks while an Admin deletes its member: the deletion takes the answer" do
    write, deletion = held_while([ :post, "/minyanims", { **answer, hold: :answer_after_validation } ],
                                 [ :delete, "/users/#{@member.id}", { headers: @admin } ])

    assert_equal [ 201, 204 ], [ write.status, deletion.status ]
    assert_not User.exists?(@member.id)
    assert_equal 0, Minyanim.where(user_id: @member.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  test "a deletion of a member held before its row is deleted: the member's answer is refused" do
    deletion, write = held_while([ :delete, "/users/#{@member.id}", { headers: @admin, hold: :answered_row_before_deleting } ],
                                 [ :post, "/minyanims", answer ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "user" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal 0, Minyanim.where(user_id: @member.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  # A second answer updates the first: it finds the first answer while the deletion that is destroying
  # it is held, and waits for it.
  test "a deletion of a service held before its row is deleted: a second answer to it is refused" do
    Minyanim.create!(user: @member, pray: @pray, status: 1)

    deletion, write = held_while([ :delete, "/prays/#{@pray.id}", { headers: @admin, hold: :answered_row_before_deleting } ],
                                 [ :post, "/minyanims", answer ])

    assert_equal [ 204, 422 ], [ deletion, write ].map { it.try(:status) || it.class }
    assert_equal({ "pray" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal 0, Minyanim.where(pray_id: @pray.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  test "a deletion of a member held before its row is deleted: the member's second answer is refused" do
    Minyanim.create!(user: @member, pray: @pray, status: 1)

    deletion, write = held_while([ :delete, "/users/#{@member.id}", { headers: @admin, hold: :answered_row_before_deleting } ],
                                 [ :post, "/minyanims", answer ])

    assert_equal [ 204, 422 ], [ deletion, write ].map { it.try(:status) || it.class }
    assert_equal({ "user" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal 0, Minyanim.where(user_id: @member.id).count
    assert_every_answer_has_a_service_and_a_member
  end

  # Destroying a member deletes the member's answers; deleting a service locks it before its answers.
  test "a deletion of a synagogue held after a member's answers are deleted, while Root deletes a service of it: both end" do
    ohel = Synagogue.create!(name: "Ohel")
    @member.update!(synagogue: ohel)
    @pray.update!(synagogue: ohel)
    Minyanim.create!(user: @member, pray: @pray, status: 1)
    root = auth_headers(users(:root))

    deletion, other = held_while([ :delete, "/synagogues/#{ohel.id}", { headers: root, hold: :answered_row_before_deleting } ],
                                 [ :delete, "/prays/#{@pray.id}", { headers: root } ])

    assert_equal [ 204, 204 ], [ deletion.status, other.status ]
    assert_not Synagogue.exists?(ohel.id)
    assert_not Pray.exists?(@pray.id)
    assert_every_answer_has_a_service_and_a_member
  ensure
    Synagogue.where(id: ohel).destroy_all
  end

  # A deletion that destroys several members destroys their answers member by member; the deletion of
  # a service destroys its answers in another order. Two members, the second of whom answered first.
  def two_members_answering(user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
    first, second = %w[ eva tom ].map do |name|
      User.create!(name: name, lastname: "Bar", email: "#{name}@race.test", password: PASSWORD, active: true,
                   password_set_at: Time.current, user_type: user_type, synagogue: synagogue)
    end
    Minyanim.create!(user: second, pray: @pray, status: 1)
    Minyanim.create!(user: first, pray: @pray, status: 1)
    [ first, second ]
  end

  test "a deletion of a user type held after a member's answers are deleted, while an Admin deletes a service: both end" do
    gabbai = UserType.create!(name: "Gabbai")
    members = two_members_answering(user_type: gabbai)
    root = auth_headers(users(:root))

    deletion, other = held_while([ :delete, "/user_types/#{gabbai.id}", { headers: root, hold: :answered_row_before_deleting } ],
                                 [ :delete, "/prays/#{@pray.id}", { headers: @admin } ])

    assert_equal [ 204, 204 ], [ deletion, other ].map { it.try(:status) || it.class }
    assert_not UserType.exists?(gabbai.id)
    assert_not User.exists?(id: members)
    assert_not Pray.exists?(@pray.id)
    assert_every_answer_has_a_service_and_a_member
  ensure
    UserType.where(id: gabbai).destroy_all
  end

  test "a deletion of a synagogue held after a member's answers are deleted, while an Admin deletes a service of another: both end" do
    ohel = Synagogue.create!(name: "Ohel")
    members = two_members_answering(synagogue: ohel)
    root = auth_headers(users(:root))

    deletion, other = held_while([ :delete, "/synagogues/#{ohel.id}", { headers: root, hold: :answered_row_before_deleting } ],
                                 [ :delete, "/prays/#{@pray.id}", { headers: @admin } ])

    assert_equal [ 204, 204 ], [ deletion, other ].map { it.try(:status) || it.class }
    assert_not Synagogue.exists?(ohel.id)
    assert_not User.exists?(id: members)
    assert_not Pray.exists?(@pray.id)
    assert_every_answer_has_a_service_and_a_member
  ensure
    Synagogue.where(id: ohel).destroy_all
  end
end
