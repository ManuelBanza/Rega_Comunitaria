require "test_helper"

class PointTest < ActiveSupport::TestCase
  def setup
    @user = users(:admin_user)
    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)

    @point = Point.new(
      title: "Test Point",
      description: "A test point for metadata functionality",
      latitude: 38.722,
      longitude: -9.139,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )
    @point.save!
  end

  # === Basic CRUD Tests ===

  test "should create point with valid attributes" do
    assert @point.valid?
    assert @point.persisted?
  end

  test "should have correct associations" do
    assert_equal @theme, @point.theme
    assert_equal @portfolio, @point.portfolio
    assert_equal @user, @point.user
    assert_equal @theme.name, @point.theme_name
    assert_equal @portfolio.name, @point.portfolio_name
  end

  # === Validation Tests ===

  test "should validate required fields" do
    point = Point.new

    assert_not point.valid?
    assert_includes point.errors[:user], "é obrigatório"
    assert_includes point.errors[:title], "não pode estar em branco"
    assert_includes point.errors[:description], "não pode estar em branco"
    assert_includes point.errors[:theme], "é obrigatório"
    assert_includes point.errors[:portfolio], "é obrigatório"
  end

  test "should validate theme is active" do
    inactive_portfolio = Portfolio.create!(
      name: "Inactive Portfolio #{SecureRandom.hex(4)}",
      description: "This portfolio is inactive",
      color: "#666666",
      active: false
    )

    inactive_theme = Theme.create!(
      name: "Inactive Theme #{SecureRandom.hex(4)}",
      description: "This theme is inactive",
      color: "#666666",
      active: false,
      portfolio: inactive_portfolio
    )

    point = Point.new(
      user: @user,
      title: "Test Point",
      description: "Test description",
      theme: inactive_theme,
      portfolio: @portfolio
    )

    assert_not point.valid?
    assert_includes point.errors[:theme], "must be active"
  end

  test "should validate portfolio is active" do
    inactive_portfolio = Portfolio.create!(
      name: "Inactive Portfolio #{SecureRandom.hex(4)}",
      description: "This portfolio is inactive",
      color: "#666666",
      active: false
    )

    point = Point.new(
      user: @user,
      title: "Test Point",
      description: "Test description",
      theme: @theme,
      portfolio: inactive_portfolio
    )

    assert_not point.valid?
    assert_includes point.errors[:portfolio], "must be active"
  end

  test "should validate theme belongs to selected portfolio" do
    other_portfolio = Portfolio.create!(
      name: "Other Portfolio #{SecureRandom.hex(4)}",
      description: "Another test portfolio",
      color: "#0000FF",
      active: true
    )

    other_theme = Theme.create!(
      name: "Other Theme #{SecureRandom.hex(4)}",
      description: "A theme for the other portfolio",
      color: "#FF00FF",
      active: true,
      portfolio: other_portfolio
    )

    point = Point.new(
      user: @user,
      title: "Test Point",
      description: "Test description",
      latitude: 38.7223,
      longitude: -9.1393,
      theme: other_theme,
      portfolio: @portfolio
    )

    assert_not point.valid?
    assert_includes point.errors[:theme], "must belong to the selected portfolio"
  end

  test "should allow valid theme-portfolio combination" do
    point = Point.new(
      user: @user,
      title: "Valid Point",
      description: "Test description with valid theme-portfolio combo",
      latitude: 38.7223,
      longitude: -9.1393,
      theme: @theme,
      portfolio: @portfolio
    )

    assert point.valid?
    assert_empty point.errors[:theme]
  end

  test "should default intervention_type to operational" do
    point = Point.create!(
      user: @user,
      title: "Default Intervention Type Point",
      description: "Point with default intervention type",
      latitude: 38.7223,
      longitude: -9.1393,
      theme: @theme,
      portfolio: @portfolio
    )

    assert_equal "operational", point.intervention_type
  end

  test "should allow valid intervention_type values" do
    point = Point.new(
      user: @user,
      title: "Planning Intervention Point",
      description: "Point with planning intervention type",
      latitude: 38.7223,
      longitude: -9.1393,
      theme: @theme,
      portfolio: @portfolio,
      intervention_type: "planning"
    )

    assert point.valid?
  end

  test "should reject invalid intervention_type values" do
    point = Point.new(
      user: @user,
      title: "Invalid Intervention Point",
      description: "Point with invalid intervention type",
      latitude: 38.7223,
      longitude: -9.1393,
      theme: @theme,
      portfolio: @portfolio,
      intervention_type: "invalid"
    )

    assert_not point.valid?
    assert_equal :inclusion, point.errors.details[:intervention_type].first[:error]
  end

  # === Display Method Tests ===

  test "should have display methods" do
    assert_equal @theme.name, @point.theme_display
    assert_equal @portfolio.name, @point.portfolio_display
    assert_equal @theme.color, @point.theme_color
    assert_equal @portfolio.color, @point.portfolio_color
  end

  test "should provide location info hash" do
    point = Point.create!(
      user: @user,
      title: "Info Point",
      description: "Point for testing location info with a very long description that should be truncated when displayed as a summary",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    info = point.location_info

    assert_equal "Info Point", info[:title]
    assert_equal "Point for testing location info with a very long description that should be truncated when displa...", info[:description]
    assert_equal @theme.name, info[:theme]
    assert_equal @portfolio.name, info[:portfolio]
    assert_equal @theme.color, info[:theme_color]
    assert_equal @portfolio.color, info[:portfolio_color]
    assert_equal 0, info[:photo_count]
  end

  # === Photo Method Tests ===

  test "should have photo methods" do
    point = Point.new(
      user: @user,
      title: "Photo Point",
      description: "Point with photo methods",
      theme: @theme,
      portfolio: @portfolio
    )

    assert_equal 0, point.photo_count
    assert_nil point.main_photo
    assert_not point.has_photos?
  end

  # === Photo Metadata Tests ===

  test "should correctly identify before resolution photos based on metadata" do
    file = fixture_file_upload("test_image.jpg", "image/jpeg")

    metadata = @point.send(:build_photo_metadata, "before")
    @point.photos.attach(io: file, filename: "before.jpg", metadata: metadata)

    assert_equal "before", @point.get_photo_context(@point.photos.first)
  end

  test "should correctly identify after resolution photos based on metadata" do
    file = fixture_file_upload("test_image.jpg", "image/jpeg")

    metadata = @point.send(:build_photo_metadata, "after")
    @point.photos.attach(io: file, filename: "after.jpg", metadata: metadata)

    assert_equal "after", @point.get_photo_context(@point.photos.first)
  end

  test "should auto-determine photo context based on point resolution status" do
    fixture_file_upload("test_image.jpg", "image/jpeg")

    # Test unresolved point (should be "before")
    metadata = @point.send(:build_photo_metadata, nil)
    assert_equal "before", metadata[:photo_context]

    # Resolve the point
    @point.resolve!

    # Test resolved point (should be "after")
    metadata = @point.send(:build_photo_metadata, nil)
    assert_equal "after", metadata[:photo_context]
  end

  test "should build photo metadata with correct structure" do
    travel_to Time.zone.parse("2024-01-15 10:00:00") do
      metadata = @point.send(:build_photo_metadata, "before")

      assert_equal "before", metadata[:photo_context]
      assert_equal "2024-01-15T10:00:00Z", metadata[:uploaded_at]
      assert_equal false, metadata[:point_resolved_status_at_upload]
      assert_nil metadata[:point_resolved_at_when_uploaded]
    end
  end

  test "should build photo metadata for resolved point" do
    @point.resolve!
    resolved_time = @point.resolved_at

    travel_to resolved_time + 1.hour do
      metadata = @point.send(:build_photo_metadata, "after")

      assert_equal "after", metadata[:photo_context]
      assert_equal true, metadata[:point_resolved_status_at_upload]
      assert_equal resolved_time.iso8601, metadata[:point_resolved_at_when_uploaded]
    end
  end

  test "should handle auto context determination correctly" do
    # Test auto context on unresolved point
    metadata = @point.send(:build_photo_metadata, "auto")
    assert_equal "before", metadata[:photo_context]

    # Resolve point and test auto context
    @point.resolve!
    metadata = @point.send(:build_photo_metadata, "auto")
    assert_equal "after", metadata[:photo_context]
  end

  test "should provide context values" do
    file1 = fixture_file_upload("test_image.jpg", "image/jpeg")
    file2 = fixture_file_upload("test_image.jpg", "image/jpeg")

    before_metadata = @point.send(:build_photo_metadata, "before")
    after_metadata = @point.send(:build_photo_metadata, "after")

    @point.photos.attach(io: file1, filename: "before.jpg", metadata: before_metadata)
    @point.photos.attach(io: file2, filename: "after.jpg", metadata: after_metadata)

    before_photo = @point.photos.first
    after_photo = @point.photos.second

    assert_equal "before", @point.get_photo_context(before_photo)
    assert_equal "after", @point.get_photo_context(after_photo)
  end

  test "should handle photos without metadata gracefully" do
    file = fixture_file_upload("test_image.jpg", "image/jpeg")

    # Attach photo without any metadata (simulate old photos)
    @point.photos.attach(io: file, filename: "no_metadata.jpg")
    photo = @point.photos.first

    # Should fallback gracefully
    assert_equal "before", @point.get_photo_context(photo)
  end

  test "should update photo context" do
    file = fixture_file_upload("test_image.jpg", "image/jpeg")
    metadata = @point.send(:build_photo_metadata, "before")
    @point.photos.attach(io: file, filename: "test.jpg", metadata: metadata)

    photo = @point.photos.first
    assert_equal "before", photo.blob.metadata["photo_context"]

    # Update context
    result = @point.update_photo_context(photo.id, "after")

    assert result
    photo.blob.reload
    assert_equal "after", photo.blob.metadata["photo_context"]
    assert photo.blob.metadata["context_updated_at"].present?
  end

  test "should return false when updating context for non-existent photo" do
    result = @point.update_photo_context(999999, "after_resolution")
    assert_not result
  end

  test "should remove photos by ids" do
    file1 = fixture_file_upload("test_image.jpg", "image/jpeg")
    file2 = fixture_file_upload("test_image.jpg", "image/jpeg")

    @point.photos.attach(io: file1, filename: "photo1.jpg")
    @point.photos.attach(io: file2, filename: "photo2.jpg")

    assert_equal 2, @point.photos.count

    photo_to_remove = @point.photos.first
    @point.remove_photos([photo_to_remove.id])

    assert_equal 1, @point.photos.reload.count
  end

  test "should handle blank photo ids for removal" do
    file = fixture_file_upload("test_image.jpg", "image/jpeg")
    @point.photos.attach(io: file, filename: "photo.jpg")

    assert_equal 1, @point.photos.count

    @point.remove_photos(nil)
    @point.remove_photos([])

    assert_equal 1, @point.photos.reload.count
  end

  # === Resolved Status Tests ===

  test "should handle resolved status" do
    point = Point.create!(
      user: @user,
      title: "Resolvable Point",
      description: "Point to test resolved functionality",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    # Initially unresolved
    assert_not point.resolved?
    assert_nil point.resolved_at
    assert_equal "Por resolver", point.resolved_status

    # Mark as resolved
    point.resolve!
    assert point.resolved?
    assert_not_nil point.resolved_at
    assert_equal "Resolvido", point.resolved_status

    # Mark as unresolved
    point.unresolve!
    assert_not point.resolved?
    assert_nil point.resolved_at
    assert_equal "Por resolver", point.resolved_status
  end

  test "should toggle resolved status" do
    point = Point.create!(
      user: @user,
      title: "Toggle Point",
      description: "Point to test toggle functionality",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    # Start unresolved, toggle to resolved
    assert_not point.resolved?
    point.toggle_resolved!
    assert point.resolved?

    # Toggle back to unresolved
    point.toggle_resolved!
    assert_not point.resolved?
  end

  # === Scope Tests ===

  test "should have resolved scopes" do
    resolved_point = Point.create!(
      user: @user,
      title: "Resolved Point",
      description: "This point is resolved",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393,
      resolved_at: 1.day.ago
    )

    unresolved_point = Point.create!(
      user: @user,
      title: "Unresolved Point",
      description: "This point is not resolved",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7224,
      longitude: -9.1394
    )

    # Test resolved scope
    resolved_points = Point.resolved
    assert_includes resolved_points, resolved_point
    assert_not_includes resolved_points, unresolved_point

    # Test unresolved scope
    unresolved_points = Point.unresolved
    assert_includes unresolved_points, unresolved_point
    assert_not_includes unresolved_points, resolved_point
  end

  test "should have scopes working" do
    romantic_portfolio = Portfolio.create!(name: "Romantic #{SecureRandom.hex(4)}", description: "Romantic places", color: "#FF69B4", active: true)
    nature_theme = Theme.create!(name: "Nature #{SecureRandom.hex(4)}", description: "Natural places", color: "#00AA00", active: true, portfolio: romantic_portfolio)

    arch_point = Point.create!(
      user: @user,
      title: "Architecture Point",
      description: "Building",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    nature_point = Point.create!(
      user: @user,
      title: "Nature Point",
      description: "Park",
      theme: nature_theme,
      portfolio: romantic_portfolio,
      latitude: 38.7224,
      longitude: -9.1394
    )

    # Test theme scope
    theme_points = Point.by_theme(@theme.id)
    assert_includes theme_points, arch_point
    assert_not_includes theme_points, nature_point

    # Test portfolio scope
    portfolio_points = Point.by_portfolio(@portfolio.id)
    assert_includes portfolio_points, arch_point
    assert_not_includes portfolio_points, nature_point

    # Test user scope
    user_points = Point.by_user(@user)
    assert_includes user_points, arch_point
    assert_includes user_points, nature_point
  end

  test "should have active scopes" do
    # Create point with active theme and portfolio (using fixtures)
    active_point = Point.create!(
      user: @user,
      title: "Active Point",
      description: "Point with active theme and portfolio",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    # Test with_active_theme scope
    active_theme_points = Point.with_active_theme
    assert_includes active_theme_points, active_point

    # Test with_active_portfolio scope
    active_portfolio_points = Point.with_active_portfolio
    assert_includes active_portfolio_points, active_point
  end

  # === Association Tests ===

  test "user should have points association" do
    point1 = Point.create!(
      user: @user,
      title: "First Point",
      description: "First point",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    point2 = Point.create!(
      user: @user,
      title: "Second Point",
      description: "Second point",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7224,
      longitude: -9.1394
    )

    assert_includes @user.points, point1
    assert_includes @user.points, point2
  end

  test "should destroy points when user is destroyed" do
    new_user = User.create!(
      email: "destroy_test_#{SecureRandom.hex(4)}@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    Point.create!(
      user: new_user,
      title: "Point to be destroyed",
      description: "This point will be destroyed with user",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    assert_difference("Point.count", -1) do
      new_user.destroy
    end
  end

  test "theme and portfolio should restrict deletion when points exist" do
    new_portfolio = Portfolio.create!(
      name: "Restrict Test Portfolio #{SecureRandom.hex(4)}",
      description: "Portfolio for restriction test",
      color: "#123456",
      active: true
    )

    new_theme = Theme.create!(
      name: "Restrict Test Theme #{SecureRandom.hex(4)}",
      description: "Theme for restriction test",
      color: "#654321",
      active: true,
      portfolio: new_portfolio
    )

    Point.create!(
      user: @user,
      title: "Restricting Point",
      description: "This point restricts theme/portfolio deletion",
      theme: new_theme,
      portfolio: new_portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    assert_raises(ActiveRecord::DeleteRestrictionError) do
      new_theme.destroy
    end

    assert_raises(ActiveRecord::DeleteRestrictionError) do
      new_portfolio.destroy
    end
  end

  test "should attach photos with metadata from uploaded files" do
    file = fixture_file_upload("test.jpg", "image/jpeg")

    @point.attach_photos_with_metadata([file], photo_context: "before")

    assert @point.photos.attached?
    assert_equal 1, @point.photos.count
  end

  test "attach_photos_with_metadata handles empty strings in photos array" do
    # This test verifies the fix for the NoMethodError that occurred when
    # photos array contained empty strings alongside valid file objects.
    #
    # When a form has multiple file input fields and the user doesn't select
    # a file for one of them, Rails includes an empty string ("") in the
    # photos array. The fix filters out these blank values before processing.
    #
    # Real params example that used to cause the error:
    #   "photos"=>["", #<ActionDispatch::Http::UploadedFile...>]

    # Simulate the actual params structure: empty string followed by a file
    empty_string = ""
    file = fixture_file_upload("test.jpg", "image/jpeg")

    # Should not raise an error - empty string should be skipped
    @point.attach_photos_with_metadata([empty_string, file])

    # Only the valid file should be attached
    assert @point.photos.attached?
    assert_equal 1, @point.photos.count
  end

  test "attach_photos_with_metadata handles multiple files with empty strings interspersed" do
    # Test that the fix properly handles realistic scenarios where users
    # upload multiple files but some form inputs remain empty.
    # This ensures empty strings don't interfere with valid file processing.

    empty_string1 = ""
    file1 = fixture_file_upload("test1.jpg", "image/jpeg")
    empty_string2 = ""
    file2 = fixture_file_upload("test2.png", "image/png")
    empty_string3 = ""

    # Should skip all empty strings and attach only the valid files
    @point.attach_photos_with_metadata([empty_string1, file1, empty_string2, file2, empty_string3])

    assert @point.photos.attached?
    assert_equal 2, @point.photos.count
  end

  private

  def fixture_file_upload(filename, content_type)
    file_content = "fake image content"
    tempfile = Tempfile.new([filename.split(".").first, ".#{filename.split(".").last}"])
    tempfile.write(file_content)
    tempfile.rewind

    ActionDispatch::Http::UploadedFile.new(
      tempfile: tempfile,
      filename: filename,
      type: content_type
    )
  end

  SAMPLE_POLYGON = [[[-9.136, 38.720], [-9.135, 38.720], [-9.135, 38.719], [-9.136, 38.719], [-9.136, 38.720]]].freeze
end

class PointGeometryTest < ActiveSupport::TestCase
  def setup
    @user = users(:admin_user)
    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)
  end

  def build_point(overrides = {})
    Point.new({
      title: "Test Point",
      description: "A test point",
      latitude: 38.72,
      longitude: -9.14,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    }.merge(overrides))
  end

  VALID_POLYGON = [[[-9.136, 38.720], [-9.135, 38.720], [-9.135, 38.719], [-9.136, 38.719], [-9.136, 38.720]]].freeze
  VALID_LINE = [[-9.137, 38.718], [-9.136, 38.719], [-9.135, 38.720]].freeze

  # === geometry_type ===

  test "geometry_type returns point for pin points" do
    assert_equal "point", build_point.geometry_type
  end

  test "geometry_type returns polygon for polygon points" do
    point = build_point(geometry_type: "polygon", geometry_coordinates: VALID_POLYGON)
    assert_equal "polygon", point.geometry_type
  end

  test "geometry_type returns line for line points" do
    point = build_point(geometry_type: "line", geometry_coordinates: VALID_LINE)
    assert_equal "line", point.geometry_type
  end

  # === has_polygon? / has_line? ===

  test "polygon? is true only for polygon type" do
    assert_not build_point.polygon?
    assert build_point(geometry_type: "polygon", geometry_coordinates: VALID_POLYGON).polygon?
    assert_not build_point(geometry_type: "line", geometry_coordinates: VALID_LINE).polygon?
  end

  test "line? is true only for line type" do
    assert_not build_point.line?
    assert_not build_point(geometry_type: "polygon", geometry_coordinates: VALID_POLYGON).line?
    assert build_point(geometry_type: "line", geometry_coordinates: VALID_LINE).line?
  end

  # === Polygon creation and validation ===

  test "should create polygon point with valid attributes" do
    point = build_point(geometry_type: "polygon", geometry_coordinates: VALID_POLYGON)
    assert point.valid?, point.errors.full_messages.inspect
  end

  test "should reject unclosed polygon ring" do
    point = build_point(
      geometry_type: "polygon",
      geometry_coordinates: [[[-9.136, 38.720], [-9.135, 38.720], [-9.135, 38.719]]]
    )
    assert_not point.valid?
    assert point.errors[:geometry_coordinates].any?
  end

  test "should reject polygon ring with fewer than 4 points" do
    point = build_point(
      geometry_type: "polygon",
      geometry_coordinates: [[[-9.136, 38.720], [-9.135, 38.720], [-9.136, 38.720]]]
    )
    assert_not point.valid?
    assert point.errors[:geometry_coordinates].any?
  end

  # === Line creation and validation ===

  test "should create line point with valid attributes" do
    point = build_point(geometry_type: "line", geometry_coordinates: VALID_LINE)
    assert point.valid?, point.errors.full_messages.inspect
  end

  test "should reject line with fewer than 2 coordinates" do
    point = build_point(geometry_type: "line", geometry_coordinates: [[-9.136, 38.720]])
    assert_not point.valid?
    assert point.errors[:geometry_coordinates].any?
  end

  test "should reject invalid geometry_type" do
    point = build_point(geometry_type: "triangle")
    assert_not point.valid?
    assert point.errors[:geometry_type].any?
  end

  # === JSON string parsing from form ===

  test "should parse geometry_coordinates from JSON string before validation" do
    json_string = "[[[-9.136,38.720],[-9.135,38.720],[-9.135,38.719],[-9.136,38.719],[-9.136,38.720]]]"
    point = build_point(geometry_type: "polygon", geometry_coordinates: json_string)
    assert point.valid?, point.errors.full_messages.inspect
    assert_instance_of Array, point.geometry_coordinates
  end
end
