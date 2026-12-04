require "test_helper"

class PraysTest < ActionDispatch::IntegrationTest
  setup { @headers = auth_headers(users(:admin)) }

  test "create returns the pray with its location" do
    post "/prays", params: { pray: { synagogue_id: synagogues(:beth_shalom).id, date: "2031-02-01T10:00:00.000Z", name: "Mincha",
                                     description: "Yahrzeit", special: true } }, headers: @headers, as: :json

    assert_response :created
    assert_equal "/prays/#{json['id']}", URI(response.location).path
    assert_equal [ "Mincha", "2031-02-01T10:00:00.000Z", true ], json.values_at("name", "date", "special")
  end

  test "create without a synagogue is a validation error" do
    post "/prays", params: { pray: { name: "Orphan", date: "2031-02-01T10:00:00Z" } }, headers: @headers, as: :json

    assert_response :unprocessable_content
    assert_equal({ "synagogue" => [ "must exist" ] }, json)
  end

  test "praysBySynagogue includes the synagogue name and only that synagogue's prays" do
    get "/praysBySynagogue", params: { synagogue_id: synagogues(:beth_shalom).id }, headers: @headers

    assert_equal [ [ "Shacharit", "Beth Shalom" ] ], json.map { it.values_at("name", "synagogue_name") }
  end

  test "todayPrays uses the caller's time zone to decide what today is" do
    travel_to Time.utc(2031, 1, 15, 6, 0) do # 22:00 on Jan 14 in Los Angeles
      @headers = auth_headers(users(:admin)) # a token of today would have expired by then
      tonight = Pray.create!(synagogue: synagogues(:beth_shalom), name: "Late Maariv", date: Time.utc(2031, 1, 15, 7, 30))

      get "/todayPrays", params: { synagogue_id: synagogues(:beth_shalom).id, timezome: "America/Los_Angeles" }, headers: @headers
      assert_equal [ tonight.id ], json.map { it["id"] }
      assert_equal "Beth Shalom", json.first["synagogue_name"]

      get "/todayPrays", params: { synagogue_id: synagogues(:beth_shalom).id, timezome: "UTC" }, headers: @headers
      assert_equal [ prays(:shacharit).id, tonight.id ].sort, json.map { it["id"] }.sort
    end
  end

  test "members read their synagogue's prays but cannot create, change or delete them" do
    member = auth_headers(users(:member))

    get "/prays/#{prays(:shacharit).id}", headers: member
    assert_response :success

    post "/prays", params: { pray: { synagogue_id: synagogues(:beth_shalom).id, name: "Mine", date: "2031-02-01T10:00:00Z" } },
                   headers: member, as: :json
    assert_response :forbidden

    put "/prays/#{prays(:shacharit).id}", params: { name: "Changed" }, headers: member, as: :json
    assert_response :forbidden

    delete "/prays/#{prays(:shacharit).id}", headers: member
    assert_response :forbidden
    assert_equal "Shacharit", prays(:shacharit).reload.name
  end

  test "another synagogue's prays are off limits, even for an Admin" do
    get "/praysBySynagogue", params: { synagogue_id: synagogues(:island).id }, headers: @headers
    assert_response :forbidden

    get "/todayPrays", params: { synagogue_id: synagogues(:island).id, timezome: "UTC" }, headers: @headers
    assert_response :forbidden

    get "/prays/#{prays(:island_maariv).id}", headers: @headers
    assert_response :forbidden

    post "/prays", params: { pray: { synagogue_id: synagogues(:island).id, name: "Theirs", date: "2031-02-01T10:00:00Z" } },
                   headers: @headers, as: :json
    assert_response :forbidden

    put "/prays/#{prays(:shacharit).id}", params: { synagogue_id: synagogues(:island).id }, headers: @headers, as: :json
    assert_response :forbidden
    assert_equal synagogues(:beth_shalom).id, prays(:shacharit).reload.synagogue_id

    delete "/prays/#{prays(:island_maariv).id}", headers: @headers
    assert_response :forbidden
  end

  test "index lists the own synagogue's prays, and every pray for Root" do
    get "/prays", headers: @headers
    assert_equal [ "Shacharit" ], json.map { it["name"] }

    get "/prays", headers: auth_headers(users(:root))
    assert_equal Pray.count, json.size
  end

  test "update and destroy" do
    put "/prays/#{prays(:shacharit).id}", params: { name: "Early Shacharit", date: "2031-01-15T13:00:00.000Z" }, headers: @headers, as: :json
    assert_response :success
    assert_equal "Early Shacharit", prays(:shacharit).reload.name

    assert_difference -> { Pray.count } => -1, -> { Minyanim.count } => -1 do
      delete "/prays/#{prays(:shacharit).id}", headers: @headers
    end
    assert_response :no_content

    get "/prays/#{prays(:shacharit).id}", headers: @headers
    assert_response :not_found
  end
end
