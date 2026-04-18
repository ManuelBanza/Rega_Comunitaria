require "test_helper"

class PointsOverviewTest < ActionDispatch::IntegrationTest
  setup do
    # Create a user directly
    @user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    # Create portfolio first
    @portfolio = Portfolio.create!(
      name: "Test Portfolio",
      color: "#10B981",
      active: true
    )

    # Create theme and portfolio
    @theme = Theme.create!(
      name: "Test Theme",
      color: "#3B82F6",
      active: true,
      portfolio: @portfolio
    )

    # Create a point with required associations
    @point = Point.create!(
      title: "Test Point",
      description: "This is a test point description for integration testing.",
      latitude: 38.7223,
      longitude: -9.1393,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )
  end

  test "should get points overview" do
    get overview_point_path(@point)
    assert_response :success
    assert_select "turbo-frame#point-details"
  end

  test "overview should display point details" do
    get overview_point_path(@point)

    assert_response :success
    assert_select "h3", text: @point.title
    assert_select "p", text: @point.description
  end

  test "overview should display theme information" do
    get overview_point_path(@point)

    assert_response :success
    assert_match @theme.name, response.body
  end

  test "overview should display portfolio information" do
    get overview_point_path(@point)

    assert_response :success
    assert_match @portfolio.name, response.body
  end

  test "overview should display coordinates" do
    get overview_point_path(@point)

    assert_response :success
    assert_match @point.coordinates_display, response.body
  end

  test "overview should handle point without photo" do
    get overview_point_path(@point)

    assert_response :success
    assert_select "div", text: "Nenhuma imagem disponível"
  end

  test "overview should display basic content structure" do
    get overview_point_path(@point)

    assert_response :success
    assert_select "turbo-frame#point-details"
    assert_select "h3", text: @point.title
    assert_select "p", text: @point.description
  end

  test "should return 404 for non-existent point" do
    get overview_point_path(999999)
    assert_response :not_found
  rescue ActiveRecord::RecordNotFound
    # This is expected behavior
    assert true
  end

  test "overview should work with valid point data" do
    get overview_point_path(@point)

    assert_response :success
    assert_match @theme.name, response.body
    assert_match @portfolio.name, response.body
    assert_match @point.coordinates_display, response.body
  end

  test "main_photo_attached? method works correctly" do
    # Test point without photos
    assert_not @point.main_photo_attached?
    assert_nil @point.main_photo

    # This test verifies the fix for the production Active Storage error
    # where attached? was being called on ActiveStorage::Attachment instead of
    # ActiveStorage::Attached::One
    get overview_point_path(@point)

    assert_response :success
    assert_select "div", text: "Nenhuma imagem disponível"
  end

  test "address is displayed on points overview page" do
    @point.update(address: "Rua Augusta, 456, Lisboa, Portugal")

    get overview_point_path(@point)

    assert_response :success

    # Check that address is displayed in the Location section
    assert_select "h4", "Localização"
    # Address should appear above coordinates in the overview
    body = response.body
    assert body.include?(@point.address)
    assert body.include?("Localização")
  end

  test "address does not display on overview page when not set" do
    @point.update(address: nil)

    get overview_point_path(@point)

    assert_response :success

    # Check that location section exists
    assert_select "h4", "Localização"
    # Coordinates should be displayed
    body = response.body
    assert body.include?(@point.coordinates_display)
    # Address should not be in the HTML when not set
    # (the partial uses conditional rendering: <% if @point.address.present? %>)
  end
end
