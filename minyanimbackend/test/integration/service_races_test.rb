require "test_helper"

# A service written into a synagogue, or out of one, while Root deletes it. The prays table has no
# foreign keys, so only the application keeps every service with a synagogue. The tests hold one
# request at the worst moment (a service's write after its checks, or the deletion after it destroyed
# the members and services it found and before it deletes its row) and send the other meanwhile.
class ServiceRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  # Holds the write of a service after its validation, in the thread the test marks.
  module HoldAfterValidation
    def valid?(...)
      super.tap { ServiceRacesTest.hold(:service_after_validation) }
    end
  end
  Pray.prepend(HoldAfterValidation)

  # Holds the deletion of a synagogue after its members and services are destroyed and before its own
  # row is deleted.
  module HoldBeforeDeletingSynagogue
    private
      def destroy_row
        ServiceRacesTest.hold(:synagogue_before_deleting_row)
        super
      end
  end
  Synagogue.prepend(HoldBeforeDeletingSynagogue)

  # Holds the current thread at this point if the test marked it, once.
  def self.hold(point)
    pause = Thread.current[point] or return
    Thread.current[point] = nil
    pause[:reached].set
    pause[:resume].wait(5)
  end

  setup do
    @root = auth_headers(users(:root))
    @ohel = Synagogue.create!(name: "Ohel")
    @ohel_admin = User.create!(name: "Ora", lastname: "Tal", email: "ora@race.test", password: PASSWORD, active: true,
                               password_set_at: Time.current, user_type: user_types(:admin), synagogue: @ohel)
    @admin = auth_headers(@ohel_admin)
  end

  teardown do
    Pray.where(name: "Race").or(Pray.where(synagogue_id: @ohel.id)).destroy_all
    User.where("email LIKE '%@race.test'").destroy_all
    Synagogue.where(id: @ohel).destroy_all
    Session.delete_all
  end

  # Sends the request from its own thread, held at the point given, if any. Returns the thread, whose
  # value is the response.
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

  def new_service = { pray: { synagogue_id: @ohel.id, name: "Race", date: 1.day.from_now } }

  def service_in(synagogue) = Pray.create!(synagogue: synagogue, name: "Race", date: 1.day.from_now)

  def assert_every_service_has_a_synagogue
    assert_empty Pray.where.missing(:synagogue).pluck(:id)
  end

  test "a service created by an Admin, held after its checks, while Root deletes the synagogue: the deletion takes it" do
    write, deletion = held_while([ :post, "/prays", { params: new_service, headers: @admin, hold: :service_after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 201, 204 ], [ write.status, deletion.status ]
    assert_not Synagogue.exists?(@ohel.id)
    assert_not Pray.exists?(name: "Race")
    assert_every_service_has_a_synagogue
  end

  test "a deletion of a synagogue held before its row is deleted: a service created in it is refused" do
    deletion, write = held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root, hold: :synagogue_before_deleting_row } ],
                                 [ :post, "/prays", { params: new_service, headers: @admin } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "synagogue" => [ "must exist" ] }, JSON.parse(write.body))
    assert_not Pray.exists?(name: "Race")
    assert_every_service_has_a_synagogue
  end

  test "a service moved in by Root, held after its checks, while Root deletes the synagogue: the deletion takes it" do
    pray = service_in(synagogues(:beth_shalom))

    write, deletion = held_while([ :put, "/prays/#{pray.id}", { params: { pray: { synagogue_id: @ohel.id } }, headers: @root,
                                                                hold: :service_after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 200, 204 ], [ write.status, deletion.status ]
    assert_not Pray.exists?(pray.id)
    assert_every_service_has_a_synagogue
  end

  test "a deletion of a synagogue held before its row is deleted: a service is not moved into it" do
    pray = service_in(synagogues(:beth_shalom))

    deletion, write = held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root, hold: :synagogue_before_deleting_row } ],
                                 [ :put, "/prays/#{pray.id}", { params: { pray: { synagogue_id: @ohel.id } }, headers: @root } ])

    assert_equal [ 204, 422 ], [ deletion.status, write.status ]
    assert_equal({ "synagogue" => [ "must exist" ] }, JSON.parse(write.body))
    assert_equal synagogues(:beth_shalom).id, pray.reload.synagogue_id
    assert_every_service_has_a_synagogue
  end

  test "a service moved out by Root, held after its checks, while Root deletes the synagogue: the service stays in the new one" do
    pray = service_in(@ohel)

    write, deletion = held_while([ :put, "/prays/#{pray.id}", { params: { pray: { synagogue_id: synagogues(:beth_shalom).id } },
                                                                headers: @root, hold: :service_after_validation } ],
                                 [ :delete, "/synagogues/#{@ohel.id}", { headers: @root } ])

    assert_equal [ 200, 204 ], [ write.status, deletion.status ]
    assert_equal synagogues(:beth_shalom).id, pray.reload.synagogue_id
    assert_every_service_has_a_synagogue
  end

  test "a deletion of a synagogue held before its row is deleted: a service moved out of it is not found" do
    pray = service_in(@ohel)

    deletion, write = held_while([ :delete, "/synagogues/#{@ohel.id}", { headers: @root, hold: :synagogue_before_deleting_row } ],
                                 [ :put, "/prays/#{pray.id}", { params: { pray: { synagogue_id: synagogues(:beth_shalom).id } },
                                                                headers: @root } ])

    assert_equal [ 204, 404 ], [ deletion.status, write.status ]
    assert_not Pray.exists?(pray.id)
    assert_every_service_has_a_synagogue
  end
end
