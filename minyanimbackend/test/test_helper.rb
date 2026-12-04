ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # The sign-in and "forgot password" attempt counts would leak from one test into the next.
    setup { ApplicationController::RATE_LIMIT_STORE.clear }
  end
end

module ApiTestHelpers
  # The password of every fixture user that chose one.
  PASSWORD = "password1".freeze

  # Starts a session for the user, as signing in does, and returns the header of its access token.
  def auth_headers(user)
    session, _refresh_token = Session.start(user)
    { "Authorization" => "Bearer #{access_token(user, session)}" }
  end

  def access_token(user, session, exp = JsonWebToken::LIFETIME.from_now)
    JsonWebToken.encode({ user_id: user.id, user_type_id: user.user_type_id, synagogue_id: user.synagogue_id,
                          session_id: session.id }, exp)
  end

  # The token of the last password link mailed.
  def mailed_password_link_token
    link = ActionMailer::Base.deliveries.last.text_part.body.to_s[%r{/#/setPassword\?token=(\S+)}, 1]
    CGI.unescape(link)
  end

  def json
    JSON.parse(response.body)
  end
end

class ActionDispatch::IntegrationTest
  include ApiTestHelpers
end
