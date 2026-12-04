require "test_helper"

# Two answers of one member to one service sent at the same moment. The minyanims table has no unique
# index on user_id and pray_id, so only the API keeps one answer per member and service. The tests
# hold each request after its validation until the other arrives (or a second passes), so that
# without a lock both would look for an answer before either saves.
class AnswerRacesTest < ActionDispatch::IntegrationTest
  # Each request needs its own database connection, so that one can wait for the other's lock.
  self.use_transactional_tests = false

  module PauseAfterValidation
    mattr_accessor :barrier, instance_accessor: false

    def valid?(...)
      super.tap { PauseAfterValidation.barrier&.wait(1) }
    end
  end
  Minyanim.prepend(PauseAfterValidation)

  setup do
    @member = users(:member)
    @pray = Pray.create!(synagogue: synagogues(:beth_shalom), name: "Mincha", date: 1.day.from_now)
  end

  teardown do
    PauseAfterValidation.barrier = nil
    Pray.where(id: @pray).destroy_all
    Session.delete_all
  end

  def answer(status) = { minyanim: { user_id: @member.id, pray_id: @pray.id, status: status } }

  test "of two answers to one service sent at the same moment, the first creates the answer and the second updates it" do
    headers = auth_headers(@member)
    PauseAfterValidation.barrier = Concurrent::CyclicBarrier.new(2)
    responses = [ 1, 3 ].map do |status|
      Thread.new do
        visitor = open_session
        visitor.post "/minyanims", params: answer(status), headers: headers, as: :json
        visitor.response
      end
    end.map(&:value).sort_by(&:status)

    assert_equal [ 200, 201 ], responses.map(&:status)
    answers = Minyanim.where(user_id: @member.id, pray_id: @pray.id)
    assert_equal 1, answers.count
    assert_equal JSON.parse(responses.first.body).values_at("id", "status"), answers.pick(:id, :status)
  end
end
