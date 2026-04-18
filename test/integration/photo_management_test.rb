require "test_helper"

class PhotoManagementTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @theme = themes(:lixo_para_recolher)
    @portfolio = portfolios(:dau)
  end

  test "complete photo management workflow" do
    sign_in @user

    # Create a new point with initial photos
    post dashboard_points_path, params: {
      point: {
        title: "Test Point with Photos",
        description: "Testing photo management functionality",
        theme_id: @theme.id,
        portfolio_id: @portfolio.id,
        latitude: 38.722252,
        longitude: -9.139337,
        photos: [
          fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg"),
          fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
        ]
      }
    }

    point = Point.last
    assert_equal 2, point.photos.count, "Point should have 2 initial photos"

    # Visit edit page
    get edit_dashboard_point_path(point)
    assert_response :success

    # Update point: remove first photo and add a new one
    first_photo_id = point.photos.first.id

    patch dashboard_point_path(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: [fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")],
        photo_ids_to_remove: [first_photo_id]
      }
    }

    assert_redirected_to dashboard_point_path(point)
    point.reload

    # Should still have 2 photos (removed 1, added 1)
    assert_equal 2, point.photos.count, "Point should still have 2 photos after update"

    # The removed photo should no longer exist
    assert_not point.photos.any? { |photo| photo.id == first_photo_id },
      "Removed photo should no longer be attached"

    # Update again: just add more photos without removing any
    initial_count = point.photos.count

    patch dashboard_point_path(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: [
          fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg"),
          fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
        ]
      }
    }

    point.reload
    assert_equal initial_count + 2, point.photos.count,
      "Should have added 2 more photos to existing ones"

    # Update again: remove all photos
    all_photo_ids = point.photos.pluck(:id)

    patch dashboard_point_path(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photo_ids_to_remove: all_photo_ids
      }
    }

    point.reload
    assert_equal 0, point.photos.count, "All photos should be removed"

    # Update again: just update other fields without touching photos
    patch dashboard_point_path(point), params: {
      point: {
        title: "Updated Title",
        description: "Updated description",
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude
      }
    }

    point.reload
    assert_equal "Updated Title", point.title
    assert_equal "Updated description", point.description
    assert_equal 0, point.photos.count, "Photo count should remain unchanged"
  end

  test "photo validation errors are handled correctly" do
    sign_in @user

    point = @user.points.create!(
      title: "Test Point",
      description: "Test description",
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.722252,
      longitude: -9.139337
    )

    # Try to add too many photos (more than 10)
    photos = Array.new(11) { fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg") }

    patch dashboard_point_path(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: photos
      }
    }

    # Should render edit form with errors
    assert_response :unprocessable_entity
    assert_includes response.body, "cannot exceed 10 images"
  end

  private

  def sign_in(user)
    post user_session_path, params: {
      user: {
        email: user.email,
        password: user.password
      }
    }
  end
end
