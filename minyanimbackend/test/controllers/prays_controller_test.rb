require 'test_helper'

class PraysControllerTest < ActionDispatch::IntegrationTest
  setup do
    @pray = prays(:one)
  end

  test "should get index" do
    get prays_url, as: :json
    assert_response :success
  end

  test "should create pray" do
    assert_difference('Pray.count') do
      post prays_url, params: { pray: { complete: @pray.complete, date: @pray.date, hour: @pray.hour, special: @pray.special } }, as: :json
    end

    assert_response 201
  end

  test "should show pray" do
    get pray_url(@pray), as: :json
    assert_response :success
  end

  test "should update pray" do
    patch pray_url(@pray), params: { pray: { complete: @pray.complete, date: @pray.date, hour: @pray.hour, special: @pray.special } }, as: :json
    assert_response 200
  end

  test "should destroy pray" do
    assert_difference('Pray.count', -1) do
      delete pray_url(@pray), as: :json
    end

    assert_response 204
  end
end
