require "test_helper"

# Two requests that give one email, in two letter cases, to two accounts at the same moment. The
# users' unique index compares exact emails, so only the model's validation sees the two as one. The
# tests hold each request after its validation until the other arrives (or a second passes), so that
# without a lock both would check the email before either saves.
class EmailRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  module PauseAfterValidation
    mattr_accessor :barrier, instance_accessor: false

    def valid?(...)
      super.tap { PauseAfterValidation.barrier&.wait(1) }
    end
  end
  User.prepend(PauseAfterValidation)

  TAKEN = { "email" => [ "has already been taken" ] }.freeze

  setup do
    @people = %w[ Ora Tal ].map do |name|
      User.create!(name: name, lastname: "Levi", email: "#{name.downcase}@example.com", password: PASSWORD, active: true,
                   password_set_at: Time.current, user_type: user_types(:user), synagogue: synagogues(:beth_shalom))
    end
  end

  teardown do
    PauseAfterValidation.barrier = nil
    Synagogue.where(name: "Ohel").destroy_all
    User.where(id: @people).or(User.where("LOWER(email) = 'eva@example.com'")).destroy_all
    Session.delete_all
  end

  # Sends every request from its own thread at once; returns their responses, sorted by status.
  def concurrently(requests)
    PauseAfterValidation.barrier = Concurrent::CyclicBarrier.new(requests.size)
    requests.map do |method, path, params, headers|
      Thread.new do
        visitor = open_session
        visitor.public_send(method, path, params: params, headers: headers || {}, as: :json)
        visitor.response
      end
    end.map(&:value).sort_by(&:status)
  end

  def accounts_with_the_email = User.where("LOWER(email) = 'eva@example.com'").count

  def registration(email, synagogue)
    { user: { name: "Eva", lastname: "Bar", email: email, password: "chosen-by-eva", synagogue_id: synagogue.id } }
  end

  test "of two registrations with one email in two cases at the same moment, only one creates an account" do
    responses = concurrently([ [ :post, "/users", registration("eva@example.com", synagogues(:beth_shalom)) ],
                               [ :post, "/users", registration("EVA@Example.com", synagogues(:island)) ] ])

    assert_equal [ 201, 422 ], responses.map(&:status)
    assert_equal TAKEN, JSON.parse(responses.last.body)
    assert_equal 1, accounts_with_the_email
  end

  test "of a synagogue registration and an invitation with one email in two cases at the same moment, only one creates an account" do
    responses = concurrently([ [ :post, "/registerSynagogue", { synagogue: { name: "Ohel" },
                                                               user: registration("eva@example.com", synagogues(:island))[:user].except(:synagogue_id) } ],
                               [ :post, "/users", { user: { name: "Eva", lastname: "Bar", email: "Eva@EXAMPLE.com",
                                                            user_type_id: user_types(:user).id, synagogue_id: synagogues(:beth_shalom).id } },
                                 auth_headers(users(:admin)) ] ])

    assert_equal 422, responses.last.status
    assert_equal TAKEN, JSON.parse(responses.last.body)
    assert_includes [ 201, 204 ], responses.first.status
    assert_equal 1, accounts_with_the_email
  end

  test "of two accounts changed to one email in two cases at the same moment, only one gets it" do
    root = auth_headers(users(:root))
    ora, tal = @people

    responses = concurrently([ [ :put, "/users/#{ora.id}", { user: { email: "eva@example.com" } }, root ],
                               [ :put, "/users/#{tal.id}", { user: { email: "EVA@example.COM" } }, root ] ])

    assert_equal [ 200, 422 ], responses.map(&:status)
    assert_equal TAKEN, JSON.parse(responses.last.body)
    assert_equal 1, accounts_with_the_email
  end
end
