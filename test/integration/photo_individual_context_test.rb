require "test_helper"

class PhotoIndividualContextTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = users(:admin_user)
    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)
    sign_in @user
  end

  test "should display photo upload section for new point" do
    get new_dashboard_point_path

    assert_response :success

    # Check that photo upload section is present
    assert_select "h3", text: /Fotos/
    assert_select "input[type='file'][name='point[photos][]']"
  end

  test "should build correct metadata for automatic context determination" do
    point = Point.create!(
      title: "Test Point",
      description: "Testing metadata building",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    # Test metadata building with automatic context (unresolved point)
    before_metadata = point.send(:build_photo_metadata, "auto")
    assert_equal "before", before_metadata[:photo_context]

    # Resolve the point and test again
    point.resolve!
    after_metadata = point.send(:build_photo_metadata, "auto")
    assert_equal "after", after_metadata[:photo_context]

    # Check that other metadata fields are present
    assert before_metadata.key?(:uploaded_at)
    assert before_metadata.key?(:point_resolved_status_at_upload)
  end

  test "should display existing photo context toggles" do
    # Create a point with existing photos that have context metadata
    point = Point.create!(
      title: "Point with existing photos",
      description: "Testing existing photo context display",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    # Attach photos with different contexts using direct blob creation
    before_metadata = {photo_context: "before", uploaded_at: Time.current.iso8601}
    after_metadata = {photo_context: "after", uploaded_at: Time.current.iso8601}

    # Create temporary files
    file1 = Tempfile.new(["before", ".jpg"])
    file1.write("fake image content")
    file1.rewind

    file2 = Tempfile.new(["after", ".jpg"])
    file2.write("fake image content")
    file2.rewind

    # Attach with metadata
    point.photos.attach(io: file1, filename: "before.jpg", metadata: before_metadata)
    point.photos.attach(io: file2, filename: "after.jpg", metadata: after_metadata)

    get edit_dashboard_point_path(point)

    assert_response :success

    # Check that existing photo context controller is present
    assert_select "div[data-controller*='photo-context']"

    # Check that toggles are present for each photo
    assert_select "input[data-photo-context-target='toggle']", count: 2

    # Check that ribbons are present
    assert_select "[data-photo-context-target='ribbon']", count: 2

    # Check that hidden inputs are present
    assert_select "input[name^='existing_photo_contexts[']", count: 2

    # Cleanup
    file1.close
    file1.unlink
    file2.close
    file2.unlink
  end

  test "should handle existing photo context updates via form submission" do
    # Create a point with a photo
    point = Point.create!(
      title: "Point for context update",
      description: "Testing context updates",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    # Create and attach photo with initial context
    file = Tempfile.new(["test", ".jpg"])
    file.write("fake image content")
    file.rewind

    initial_metadata = {photo_context: "before", uploaded_at: Time.current.iso8601}
    point.photos.attach(io: file, filename: "test.jpg", metadata: initial_metadata)
    photo_id = point.photos.first.id

    # Update the photo context via form submission
    patch dashboard_point_path(point), params: {
      point: {
        title: "Updated Point"
      },
      existing_photo_contexts: {
        photo_id.to_s => "after"
      }
    }

    assert_response :redirect
    point.reload

    # Verify the photo context was updated
    updated_photo = point.photos.first
    assert_equal "after", updated_photo.blob.metadata["photo_context"]
    assert updated_photo.blob.metadata.key?("context_updated_at")

    # Cleanup
    file.close
    file.unlink
  end

  test "should update photo positions via form submission" do
    point = Point.create!(
      title: "Point for position update",
      description: "Testing position updates",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    # Create and attach multiple photos
    file1 = Tempfile.new(["photo1", ".jpg"])
    file1.write("fake image content 1")
    file1.rewind

    file2 = Tempfile.new(["photo2", ".jpg"])
    file2.write("fake image content 2")
    file2.rewind

    file3 = Tempfile.new(["photo3", ".jpg"])
    file3.write("fake image content 3")
    file3.rewind

    point.photos.attach(io: file1, filename: "photo1.jpg", metadata: {photo_context: "before"})
    point.photos.attach(io: file2, filename: "photo2.jpg", metadata: {photo_context: "before"})
    point.photos.attach(io: file3, filename: "photo3.jpg", metadata: {photo_context: "before"})

    photo_ids = point.photos.map(&:id)

    # Update positions via form submission (reverse order)
    patch dashboard_point_path(point), params: {
      point: {
        title: "Updated Point"
      },
      photo_positions: {
        photo_ids[0].to_s => "2",
        photo_ids[1].to_s => "1",
        photo_ids[2].to_s => "0"
      }
    }

    assert_response :redirect
    point.reload

    # Verify positions were updated
    assert_equal 2, point.get_photo_position(point.photos.find { |p| p.id == photo_ids[0] })
    assert_equal 1, point.get_photo_position(point.photos.find { |p| p.id == photo_ids[1] })
    assert_equal 0, point.get_photo_position(point.photos.find { |p| p.id == photo_ids[2] })

    # Cleanup
    file1.close
    file1.unlink
    file2.close
    file2.unlink
    file3.close
    file3.unlink
  end

  test "should sort photos by context first then position" do
    point = Point.create!(
      title: "Point for sorting test",
      description: "Testing photo sorting",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    # Create photos with different contexts and positions
    file1 = Tempfile.new(["before1", ".jpg"])
    file1.write("fake image content 1")
    file1.rewind

    file2 = Tempfile.new(["after1", ".jpg"])
    file2.write("fake image content 2")
    file2.rewind

    file3 = Tempfile.new(["before2", ".jpg"])
    file3.write("fake image content 3")
    file3.rewind

    file4 = Tempfile.new(["after2", ".jpg"])
    file4.write("fake image content 4")
    file4.rewind

    # Attach with specific contexts and positions
    point.photos.attach(io: file1, filename: "before1.jpg", metadata: {photo_context: "before", position: 1})
    point.photos.attach(io: file2, filename: "after1.jpg", metadata: {photo_context: "after", position: 1})
    point.photos.attach(io: file3, filename: "before2.jpg", metadata: {photo_context: "before", position: 0})
    point.photos.attach(io: file4, filename: "after2.jpg", metadata: {photo_context: "after", position: 0})

    sorted = point.photos_sorted

    # After photos should come first (sorted by position), then before photos (sorted by position)
    assert_equal "after", point.get_photo_context(sorted[0])
    assert_equal 0, point.get_photo_position(sorted[0])
    assert_equal "after", point.get_photo_context(sorted[1])
    assert_equal 1, point.get_photo_position(sorted[1])
    assert_equal "before", point.get_photo_context(sorted[2])
    assert_equal 0, point.get_photo_position(sorted[2])
    assert_equal "before", point.get_photo_context(sorted[3])
    assert_equal 1, point.get_photo_position(sorted[3])

    # Cleanup
    file1.close
    file1.unlink
    file2.close
    file2.unlink
    file3.close
    file3.unlink
    file4.close
    file4.unlink
  end

  test "should display reorder controller on edit page" do
    point = Point.create!(
      title: "Point for reorder display test",
      description: "Testing reorder UI",
      theme: @theme,
      portfolio: @portfolio,
      user: @user,
      latitude: 38.722,
      longitude: -9.139
    )

    file = Tempfile.new(["test", ".jpg"])
    file.write("fake image content")
    file.rewind

    point.photos.attach(io: file, filename: "test.jpg", metadata: {photo_context: "before"})

    get edit_dashboard_point_path(point)

    assert_response :success

    # Check that reorder controller is present
    assert_select "div[data-controller*='photo-reorder']"

    # Check that draggable items are present
    assert_select "[data-photo-reorder-target='item']", count: 1

    # Check that position inputs are present
    assert_select "input[name^='photo_positions[']", count: 1

    # Cleanup
    file.close
    file.unlink
  end
end
