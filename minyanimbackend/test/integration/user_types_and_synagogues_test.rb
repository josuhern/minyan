require "test_helper"

class UserTypesAndSynagoguesTest < ActionDispatch::IntegrationTest
  test "default and admin user types are public" do
    get "/defaultUserType"
    assert_equal "User", json["name"]

    get "/adminUserType"
    assert_equal "Admin", json["name"]
  end

  test "user type CRUD with unique names" do
    headers = auth_headers(users(:root))

    post "/user_types", params: { user_type: { name: "Gabbai" } }, headers: headers, as: :json
    assert_response :created
    id = json["id"]

    post "/user_types", params: { user_type: { name: "Gabbai" } }, headers: headers, as: :json
    assert_response :unprocessable_content
    assert_equal({ "name" => [ "has already been taken" ] }, json)

    put "/user_types/#{id}", params: { name: "Gabbai2" }, headers: headers, as: :json
    assert_equal "Gabbai2", json["name"]

    delete "/user_types/#{id}", headers: headers
    assert_response :no_content
  end

  test "synagogues can be listed, shown and created without a token" do
    get "/synagogues"
    assert_equal [ "Beth Shalom", "Island Synagogue" ], json.map { it["name"] }.sort

    get "/synagogues/#{synagogues(:island).id}"
    assert_equal "Island Synagogue", json["name"]

    post "/synagogues", params: { synagogue: { name: "New", address: "2 Main St", phone: "+1", message: "Come" } }, as: :json
    assert_response :created
    assert_equal "/synagogues/#{json['id']}", URI(response.location).path
  end

  test "synagogue update and destroy need a token" do
    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { message: "New text" }, as: :json
    assert_response :unauthorized

    put "/synagogues/#{synagogues(:beth_shalom).id}", params: { message: "New text" }, headers: auth_headers(users(:admin)), as: :json
    assert_equal "New text", json["message"]

    assert_difference -> { User.count } => -3 do
      delete "/synagogues/#{synagogues(:beth_shalom).id}", headers: auth_headers(users(:root))
    end
  end
end
