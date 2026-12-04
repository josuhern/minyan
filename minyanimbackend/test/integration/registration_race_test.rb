require "test_helper"

# Two people registering one email at the same moment: both pass the uniqueness validation, and the
# database's unique index refuses the second insert. The tests insert the other account right after
# validation, where the other request would have.
class RegistrationRaceTest < ActionDispatch::IntegrationTest
  module RegisterTheSameEmailAfterValidation
    mattr_accessor :email, instance_accessor: false

    def valid?(...)
      super.tap do
        taken = RegisterTheSameEmailAfterValidation.email
        if taken && new_record? && email == taken
          RegisterTheSameEmailAfterValidation.email = nil
          User.insert!({ name: "Other", email: taken, user_type_id: user_type_id, synagogue_id: Synagogue.first.id,
                         active: true, created_at: Time.current, updated_at: Time.current })
        end
      end
    end
  end
  User.prepend(RegisterTheSameEmailAfterValidation)

  teardown { RegisterTheSameEmailAfterValidation.email = nil }

  test "the second of two registrations with one email gets the model's taken-email error" do
    RegisterTheSameEmailAfterValidation.email = "eli@example.com"
    post "/users", params: { user: { name: "Eli", lastname: "Stern", email: "eli@example.com", password: "chosen-by-eli",
                                     synagogue_id: synagogues(:island).id } }, as: :json

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end

  test "the second of two synagogue registrations with one email gets the model's taken-email error" do
    RegisterTheSameEmailAfterValidation.email = "eli@example.com"
    assert_no_difference "Synagogue.count" do
      post "/registerSynagogue", params: { synagogue: { name: "Ohel" },
                                           user: { name: "Eli", lastname: "Stern", email: "eli@example.com", password: "chosen-by-eli" } },
                                 as: :json
    end

    assert_response :unprocessable_content
    assert_equal({ "email" => [ "has already been taken" ] }, json)
  end
end
