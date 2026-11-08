require "test_helper"

class DepotFilesTest < ActionDispatch::IntegrationTest
  setup { @owner = users(:member) }
  teardown { FileUtils.rm_rf(DepotFilesController::STORAGE_ROOT.join("profile", @owner.id)) }

  def upload(file_name: "avatar")
    post "/depot_files", headers: auth_headers(@owner), params: {
      file_name: "avatar.png",
      depot_file: { owner_id: @owner.id, file: fixture_file_upload("avatar.png", "image/png"), file_name: file_name,
                    originalName: "avatar.png", location: "profile" }
    }
  end

  test "upload, list, download and delete a file" do
    get "/depot_files", params: { owner: @owner.id }
    assert_response :no_content

    upload
    assert_response :created
    path = DepotFilesController::STORAGE_ROOT.join("profile", @owner.id, "avatar.png").to_s
    assert_equal [ "avatar", path ], json.values_at("file_name", "path_file")
    id = json["id"]

    get "/depot_files", params: { owner: @owner.id }
    assert_equal [ id ], json.map { it["id"] }

    get "/uniqueFile", params: { owner: @owner.id }, headers: auth_headers(@owner)
    assert_equal id, json["id"]

    get "/depot_files/#{id}"
    assert_response :success
    assert_equal "image/*", response.media_type
    assert_match(/\Ainline/, response.headers["Content-Disposition"])
    assert_equal File.binread(file_fixture("avatar.png")), response.body

    delete "/depot_files/#{id}", headers: auth_headers(@owner)
    assert_response :no_content
    assert_not File.exist?(path)
  end

  test "a second upload with the same name gets a random suffix" do
    upload
    upload

    assert_match %r{/avatar\d+\.png\z}, json["path_file"]
  end

  test "path segments from the client cannot escape the storage folder" do
    upload(file_name: "../../../escape")

    assert_response :created
    assert json["path_file"].start_with?(DepotFilesController::STORAGE_ROOT.join("profile", @owner.id).to_s)
  end

  test "files outside the storage folder are never served" do
    record = DepotFile.create!(owner_id: @owner.id, file_name: "passwd", path_file: "/etc/passwd")

    get "/depot_files/#{record.id}"

    assert_response :not_found
  end
end
