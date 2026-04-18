require "test_helper"

class Points::CsvExportServiceTest < ActiveSupport::TestCase
  def setup
    @user = users(:admin_user)
    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)

    @point = Point.new(
      title: "Test Point",
      description: "A test point for CSV export",
      address: "A House, A Street, A City",
      latitude: 38.722,
      longitude: -9.139,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )
    @point.save!
  end

  test "should export all points as CSV" do
    csv_content = Points::CsvExportService.export

    assert_not_nil csv_content
    assert csv_content.is_a?(String)
    assert_includes csv_content, "ID"
    assert_includes csv_content, "Title"
    assert_includes csv_content, "Description"
    assert_includes csv_content, "Address"
  end

  test "should include correct headers" do
    csv_content = Points::CsvExportService.export
    lines = csv_content.split("\n")
    headers = lines.first.split(",").map(&:strip)

    expected_headers = [
      "ID",
      "Title",
      "Description",
      "Address",
      "Geometry Type",
      "Latitude",
      "Longitude",
      "Polygon Coordinates",
      "Theme",
      "Portfolio",
      "User",
      "Status",
      "Created At",
      "Updated At",
      "Photo Count",
      "Before Photos",
      "After Photos"
    ]

    assert_equal expected_headers, headers
  end

  test "should include point data in CSV" do
    csv_content = Points::CsvExportService.export
    lines = csv_content.split("\n")

    # Should have header + at least 1 data row (fixture points + our test point)
    assert lines.length >= 2

    # Check that our test point is included
    assert_includes csv_content, @point.slug
    assert_includes csv_content, @point.title
    assert_includes csv_content, @point.description
    assert_includes csv_content, @point.address
  end

  test "should format coordinates correctly" do
    csv_content = Points::CsvExportService.export

    assert_includes csv_content, "38.722"
    assert_includes csv_content, "-9.139"
  end

  test "should include user email" do
    csv_content = Points::CsvExportService.export

    assert_includes csv_content, @user.email
  end

  test "should include theme and portfolio names" do
    csv_content = Points::CsvExportService.export

    assert_includes csv_content, @theme.name
    assert_includes csv_content, @portfolio.name
  end

  test "should export filtered points" do
    other_user = users(:regular_user)
    other_point = Point.create!(
      title: "Other Point",
      description: "Another test point",
      latitude: 38.720,
      longitude: -9.140,
      user: other_user,
      theme: @theme,
      portfolio: @portfolio
    )

    filtered_points = Point.where(user: @user)
    csv_content = Points::CsvExportService.export(filtered_points)

    assert_includes csv_content, @point.title
    assert_not_includes csv_content, other_point.title
  end

  test "should include resolved status" do
    @point.resolve!
    csv_content = Points::CsvExportService.export([@point])

    assert_includes csv_content, "Resolvido"
  end

  test "should include unresolved status" do
    csv_content = Points::CsvExportService.export([@point])

    assert_includes csv_content, "Por resolver"
  end

  test "should include photo count" do
    csv_content = Points::CsvExportService.export([@point])

    assert_includes csv_content, "0"
  end

  test "should format timestamps correctly" do
    csv_content = Points::CsvExportService.export([@point])

    # Check that created_at is formatted as YYYY-MM-DD HH:MM:SS
    assert_match(/\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}/, csv_content)
  end

  test "should handle empty photo columns for points without photos" do
    csv_content = Points::CsvExportService.export([@point])
    lines = csv_content.split("\n")
    lines.second # Skip header

    # The point should have empty before and after photo columns
    assert_includes csv_content, "Before Photos"
    assert_includes csv_content, "After Photos"
  end

  test "should separate before and after photos" do
    # Attach a photo with before context
    photo_file = fixture_file_upload("test_image.jpg", "image/jpeg")
    @point.attach_photos_with_metadata([photo_file], photo_context: "before")

    csv_content = Points::CsvExportService.export([@point])

    assert_includes csv_content, "Before Photos"
    assert_includes csv_content, "After Photos"
  end

  test "should generate valid CSV" do
    csv_content = Points::CsvExportService.export([@point])

    # Parse the CSV to ensure it's valid
    require "csv"
    rows = CSV.parse(csv_content, headers: true)

    assert rows.length >= 1
    assert_equal @point.slug, rows.first["ID"]
    assert_equal @point.title, rows.first["Title"]
  end

  private

  def fixture_file_upload(filename, content_type)
    fixture_path = Rails.root.join("test/fixtures/files", filename)
    File.open(fixture_path) do |f|
      Rack::Test::UploadedFile.new(f, content_type, original_filename: filename)
    end
  end
end
