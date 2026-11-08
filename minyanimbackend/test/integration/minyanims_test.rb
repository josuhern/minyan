require "test_helper"

class MinyanimsTest < ActionDispatch::IntegrationTest
  setup { @headers = auth_headers(users(:member)) }

  def answer(status)
    post "/minyanims", params: { minyanim: { user_id: users(:member).id, pray_id: prays(:shacharit).id, status: status } },
                       headers: @headers, as: :json
  end

  test "the first answer creates the record and later answers update it" do
    answer(1)
    assert_response :created
    id = json["id"]
    assert_equal "/minyanims/#{id}", URI(response.location).path

    assert_no_difference -> { Minyanim.count } do
      answer(2)
    end
    assert_response :success
    assert_equal [ id, 2 ], json.values_at("id", "status")
  end

  test "getAttendance lists answers with the member's name" do
    answer(3)

    get "/getAttendance", params: { pray_id: prays(:shacharit).id }, headers: @headers

    rows = json.map { it.values_at("user_name", "user_lastname", "status") }.sort
    assert_equal [ [ "Ana", "Levi", 3 ], [ "Ben", "Cohen", 1 ] ], rows
  end

  test "show, update and destroy" do
    record = minyanims(:admin_attends_shacharit)

    get "/minyanims/#{record.id}", headers: @headers
    assert_equal 1, json["status"]

    put "/minyanims/#{record.id}", params: { minyanim: { status: 3 } }, headers: @headers, as: :json
    assert_equal 3, record.reload.status

    delete "/minyanims/#{record.id}", headers: @headers
    assert_response :no_content
  end
end
