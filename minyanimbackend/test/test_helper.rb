ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  end
end

module ApiTestHelpers
  # The frontend sends the raw token (no "Bearer " prefix) in the Authorization header.
  def auth_headers(user)
    { "Authorization" => JsonWebToken.encode(user_id: user.id, user_type_id: user.user_type_id, synagogue_id: user.synagogue_id) }
  end

  def json
    JSON.parse(response.body)
  end
end

class ActionDispatch::IntegrationTest
  include ApiTestHelpers
end
