require 'test_helper'

class MinyanimsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @minyanim = minyanims(:one)
  end

  test "should get index" do
    get minyanims_url, as: :json
    assert_response :success
  end

  test "should create minyanim" do
    assert_difference('Minyanim.count') do
      post minyanims_url, params: { minyanim: { name: @minyanim.name } }, as: :json
    end

    assert_response 201
  end

  test "should show minyanim" do
    get minyanim_url(@minyanim), as: :json
    assert_response :success
  end

  test "should update minyanim" do
    patch minyanim_url(@minyanim), params: { minyanim: { name: @minyanim.name } }, as: :json
    assert_response 200
  end

  test "should destroy minyanim" do
    assert_difference('Minyanim.count', -1) do
      delete minyanim_url(@minyanim), as: :json
    end

    assert_response 204
  end
end
