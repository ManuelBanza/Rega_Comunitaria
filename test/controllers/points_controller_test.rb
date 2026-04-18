require "test_helper"

class PointsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def setup
    @user = users(:admin_user)
    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)

    # Create test points with different resolved statuses
    @resolved_point = points(:lixo_rua_augusta)
    @resolved_point.update!(resolved_at: 1.day.ago)

    @unresolved_point = points(:esplanada_irregular_bairro_alto)
    @unresolved_point.update!(resolved_at: nil)
  end

  test "should get index with JSON format" do
    get points_path, as: :json
    assert_response :success

    json_response = JSON.parse(response.body)
    assert json_response.has_key?("points")
    assert json_response.has_key?("themes")
    assert json_response.has_key?("portfolios")
    assert json_response.has_key?("intervention_types")
    assert json_response.has_key?("meta")
  end

  test "should include resolved status in points JSON" do
    get points_path, as: :json
    assert_response :success

    json_response = JSON.parse(response.body)
    points = json_response["points"]

    assert points.any? { |point| point.has_key?("resolved") }
  end

  test "should include intervention types in points JSON" do
    get points_path, as: :json
    assert_response :success

    json_response = JSON.parse(response.body)
    points = json_response["points"]
    intervention_types = json_response["intervention_types"]

    assert points.any? { |point| point.has_key?("intervention_type") }
    assert intervention_types.is_a?(Hash)
    assert intervention_types["operational"].to_i > 0
    assert intervention_types["planning"].to_i > 0
  end

  test "should have both resolved and unresolved points in test data" do
    get points_path, as: :json
    assert_response :success

    json_response = JSON.parse(response.body)
    points = json_response["points"]

    resolved_points = points.select { |point| point["resolved"] == true }
    unresolved_points = points.select { |point| point["resolved"] == false }

    assert resolved_points.any?, "Should have at least one resolved point"
    assert unresolved_points.any?, "Should have at least one unresolved point"
  end
end
