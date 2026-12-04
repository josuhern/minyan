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

  test "members answer only for themselves and only for prays of their synagogue" do
    post "/minyanims", params: { minyanim: { user_id: users(:admin).id, pray_id: prays(:shacharit).id, status: 3 } },
                       headers: @headers, as: :json
    assert_response :forbidden
    assert_equal 1, minyanims(:admin_attends_shacharit).reload.status

    post "/minyanims", params: { minyanim: { user_id: users(:member).id, pray_id: prays(:island_maariv).id, status: 1 } },
                       headers: @headers, as: :json
    assert_response :forbidden
  end

  test "attendance of another synagogue's pray is forbidden" do
    get "/getAttendance", params: { pray_id: prays(:island_maariv).id }, headers: @headers

    assert_response :forbidden
  end

  test "the owner can show, update and destroy their answer" do
    record = minyanims(:admin_attends_shacharit)
    headers = auth_headers(users(:admin))

    get "/minyanims/#{record.id}", headers: headers
    assert_equal 1, json["status"]

    put "/minyanims/#{record.id}", params: { minyanim: { status: 3, user_id: users(:member).id } }, headers: headers, as: :json
    assert_equal [ 3, users(:admin).id ], record.reload.values_at(:status, :user_id)

    delete "/minyanims/#{record.id}", headers: headers
    assert_response :no_content
  end

  test "someone else's answer cannot be read, changed or deleted" do
    record = minyanims(:admin_attends_shacharit)

    get "/minyanims/#{record.id}", headers: @headers
    assert_response :forbidden

    put "/minyanims/#{record.id}", params: { minyanim: { status: 3 } }, headers: @headers, as: :json
    assert_response :forbidden

    delete "/minyanims/#{record.id}", headers: @headers
    assert_response :forbidden
    assert_equal 1, record.reload.status
  end

  # 1 = I will be there, 2 = available, if needed, 3 = not available.
  INVALID_STATUSES = [ 0, -1, 4, 99, "abc", "", 1.5, "2.0", nil, true ].freeze

  test "an answer is refused unless its status is 1, 2 or 3, and nothing is stored" do
    INVALID_STATUSES.each do |status|
      assert_no_difference -> { Minyanim.count } do
        answer(status)
      end
      assert_response :unprocessable_content, "status #{status.inspect}"
      assert json.key?("status"), "status #{status.inspect}: #{response.body}"
    end

    [ 1, 2, 3, "3" ].each do |status|
      answer(status)
      assert_response :success, "status #{status.inspect}"
      assert_equal status.to_i, json["status"]
    end
  end

  test "a second answer or a change to an answer is refused unless its status is 1, 2 or 3" do
    record = minyanims(:admin_attends_shacharit)
    headers = auth_headers(users(:admin))

    INVALID_STATUSES.each do |status|
      post "/minyanims", params: { minyanim: { user_id: users(:admin).id, pray_id: prays(:shacharit).id, status: status } },
                         headers: headers, as: :json
      assert_response :unprocessable_content, "POST status #{status.inspect}"

      put "/minyanims/#{record.id}", params: { minyanim: { status: status } }, headers: headers, as: :json
      assert_response :unprocessable_content, "PUT status #{status.inspect}"
      assert_equal 1, record.reload.status
    end
  end

  test "an answer stored with another status is still read, and changed to a valid one" do
    record = minyanims(:admin_attends_shacharit)
    record.update_column(:status, 0)
    headers = auth_headers(users(:admin))

    get "/minyanims/#{record.id}", headers: headers
    assert_response :success
    assert_equal 0, json["status"]

    get "/getAttendance", params: { pray_id: prays(:shacharit).id }, headers: headers
    assert_response :success
    assert_equal [ 0 ], json.map { it["status"] }

    put "/minyanims/#{record.id}", params: { minyanim: { user_id: users(:admin).id } }, headers: headers, as: :json
    assert_response :success
    assert_equal 0, record.reload.status

    put "/minyanims/#{record.id}", params: { minyanim: { status: 2 } }, headers: headers, as: :json
    assert_response :success
    assert_equal 2, record.reload.status
  end

  test "only Root lists every answer" do
    get "/minyanims", headers: @headers
    assert_response :forbidden

    get "/minyanims", headers: auth_headers(users(:root))
    assert_response :success
  end
end
