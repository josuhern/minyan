require 'test_helper'

class SynagoguesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @synagogue = synagogues(:one)
  end

  test "should get index" do
    get synagogues_url, as: :json
    assert_response :success
  end

  test "should create synagogue" do
    assert_difference('Synagogue.count') do
      post synagogues_url, params: { synagogue: { address: @synagogue.address, name: @synagogue.name, phone: @synagogue.phone } }, as: :json
    end

    assert_response 201
  end

  test "should show synagogue" do
    get synagogue_url(@synagogue), as: :json
    assert_response :success
  end

  test "should update synagogue" do
    patch synagogue_url(@synagogue), params: { synagogue: { address: @synagogue.address, name: @synagogue.name, phone: @synagogue.phone } }, as: :json
    assert_response 200
  end

  test "should destroy synagogue" do
    assert_difference('Synagogue.count', -1) do
      delete synagogue_url(@synagogue), as: :json
    end

    assert_response 204
  end
end
