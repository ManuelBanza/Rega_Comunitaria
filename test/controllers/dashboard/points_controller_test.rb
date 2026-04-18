require "test_helper"

class Dashboard::PointsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @admin_user = User.create!(
      email: "admin@example.com",
      password: "password123",
      password_confirmation: "password123",
      admin: true
    )

    @other_user = User.create!(
      email: "other@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @portfolio = Portfolio.create!(
      name: "Test Portfolio",
      description: "A test portfolio",
      color: "#00FF00",
      active: true
    )

    @theme = Theme.create!(
      name: "Test Theme",
      description: "A test theme",
      color: "#FF0000",
      active: true,
      portfolio: @portfolio
    )

    @point = Point.create!(
      title: "Test Point",
      description: "A test point description",
      address: "A house, a street, a city",
      user: @user,
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.736946,
      longitude: -9.142685
    )

    @other_point = Point.create!(
      title: "Other User Point",
      description: "This belongs to another user",
      user: @other_user,
      theme: @theme,
      portfolio: @portfolio,
      latitude: 38.736946,
      longitude: -9.142685
    )
  end

  test "should get index" do
    sign_in @user
    get dashboard_points_path
    assert_response :success
    assert_select "h1", text: "Meus Pontos"
  end

  test "should get new" do
    sign_in @user
    get new_dashboard_point_path
    assert_response :success
    assert_select "h1", text: "Novo Ponto"
    assert_select "form"
    assert_select "label", text: "Título"
    assert_select "label", text: "Descrição"
    assert_select "label", text: "Tema"
    assert_select "label", text: "Pelouro"
    assert_select "h3", text: "Fotos"
  end

  test "should create point with valid attributes" do
    sign_in @user
    assert_difference("Point.count") do
      post dashboard_points_path, params: {
        point: {
          title: "Novo Ponto de Teste",
          description: "Descrição do novo ponto de teste",
          theme_id: @theme.id,
          portfolio_id: @portfolio.id,
          latitude: 38.736946,
          longitude: -9.142685
        }
      }
    end

    point = Point.last
    assert_redirected_to dashboard_point_path(point)
    assert_equal "Novo Ponto de Teste", point.title
    assert_equal @user, point.user
  end

  test "should not create point with invalid attributes" do
    sign_in @user
    assert_no_difference("Point.count") do
      post dashboard_points_path, params: {
        point: {
          title: "",
          description: "",
          theme_id: nil,
          portfolio_id: nil,
          latitude: nil,
          longitude: nil
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select "div.bg-red-50"
  end

  test "should show point" do
    sign_in @user
    get dashboard_point_path(@point)
    assert_response :success
    assert_select "h1", text: @point.title
    assert_select "h3", text: "Descrição"
    assert_select "h3", text: "Informações Adicionais"
  end

  test "should show intervention type badge on point" do
    sign_in @user
    @point.update!(intervention_type: "planning")

    get dashboard_point_path(@point)
    assert_response :success
    assert_select "span", text: "Planeamento"
  end

  test "should get edit" do
    sign_in @user
    get edit_dashboard_point_path(@point)
    assert_response :success
    assert_select "h1", text: "Editar Ponto"
    assert_select "form"
    assert_select "input[value='#{@point.title}']"
    assert_select "label", text: "Tipo de intervenção"
    assert_select "select[name='point[intervention_type]']"
  end

  test "should update point" do
    sign_in @user
    patch dashboard_point_path(@point), params: {
      point: {
        title: "Título Atualizado",
        description: "Descrição atualizada",
        latitude: 38.736946,
        longitude: -9.142685
      }
    }

    assert_redirected_to dashboard_point_path(@point)
    @point.reload
    assert_equal "Título Atualizado", @point.title
    assert_equal "Descrição atualizada", @point.description
  end

  test "should not update point with invalid attributes" do
    sign_in @user
    patch dashboard_point_path(@point), params: {
      point: {
        title: "",
        description: "",
        latitude: nil,
        longitude: nil
      }
    }

    assert_response :unprocessable_entity
    assert_select "div.bg-red-50"
  end

  test "should destroy point" do
    sign_in @user
    assert_difference("Point.count", -1) do
      delete dashboard_point_path(@point)
    end

    assert_redirected_to dashboard_points_path
  end

  test "should access points of other users" do
    sign_in @user
    get dashboard_point_path(@other_point)
    assert_response :success
  end

  test "admin user can view all points in index" do
    sign_in @admin_user

    get dashboard_points_path
    assert_response :success
    assert_select "h1", text: "Todos os Pontos"

    # Should see both users' points
    assert_includes response.body, @point.title
    assert_includes response.body, @other_point.title
    assert_includes response.body, @user.email
    assert_includes response.body, @other_user.email
  end

  test "regular user only sees their own points in index" do
    sign_in @user
    get dashboard_points_path
    assert_response :success
    assert_select "h1", text: "Meus Pontos"

    # Should see only their own point
    assert_includes response.body, @point.title
    assert_not_includes response.body, @other_point.title
    assert_not_includes response.body, @other_user.email
  end

  test "admin user can view any point" do
    sign_in @admin_user

    get dashboard_point_path(@other_point)
    assert_response :success
    assert_select "h1", text: @other_point.title
  end

  test "admin user can edit any point" do
    sign_in @admin_user

    get edit_dashboard_point_path(@other_point)
    assert_response :success
    assert_select "h1", text: "Editar Ponto"
    assert_select "input[value='#{@other_point.title}']"
  end

  test "admin user can update any point" do
    sign_in @admin_user

    patch dashboard_point_path(@other_point), params: {
      point: {
        title: "Updated by Admin",
        description: "Updated description",
        latitude: 38.736946,
        longitude: -9.142685
      }
    }

    assert_redirected_to dashboard_point_path(@other_point)
    @other_point.reload
    assert_equal "Updated by Admin", @other_point.title
    assert_equal "Updated description", @other_point.description
  end

  test "admin user can delete any point" do
    sign_in @admin_user

    assert_difference("Point.count", -1) do
      delete dashboard_point_path(@other_point)
    end

    assert_redirected_to dashboard_points_path
  end

  test "should require authentication" do
    sign_out @user

    get dashboard_points_path
    assert_redirected_to new_user_session_path

    get new_dashboard_point_path
    assert_redirected_to new_user_session_path

    get dashboard_point_path(@point)
    assert_redirected_to new_user_session_path
  end

  private

  def sign_in(user)
    post user_session_path, params: {
      user: {
        email: user.email,
        password: "password123"
      }
    }
  end

  def sign_out(user)
    delete destroy_user_session_path
  end

  test "should not create point with mismatched theme and portfolio" do
    sign_in @user
    # Create another portfolio
    other_portfolio = Portfolio.create!(
      name: "Other Portfolio",
      description: "Another portfolio",
      color: "#0000FF",
      active: true
    )

    # Create a theme for the other portfolio
    other_theme = Theme.create!(
      name: "Other Theme",
      description: "Theme for other portfolio",
      color: "#FF00FF",
      active: true,
      portfolio: other_portfolio
    )

    # Try to create point with theme from one portfolio but selecting different portfolio
    assert_no_difference("Point.count") do
      post dashboard_points_path, params: {
        point: {
          title: "Test Point",
          description: "Test description",
          latitude: 38.7223,
          longitude: -9.1393,
          theme_id: other_theme.id,
          portfolio_id: @portfolio.id
        }
      }
    end

    assert_response :unprocessable_entity
    # Check that the validation error exists in the response
    assert_includes response.body, "must belong to the selected portfolio"
  end

  test "should preserve existing photos when updating without new photos" do
    sign_in @user

    # Create a point that belongs to the test user
    point = @user.points.create!(
      title: "Test Point",
      description: "Test description",
      theme: themes(:lixo_para_recolher),
      portfolio: portfolios(:dau),
      latitude: 38.722252,
      longitude: -9.139337
    )

    photo = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    point.photos.attach(photo)

    initial_photo_count = point.photos.count

    # Update point without providing new photos or removals
    patch dashboard_point_url(point), params: {
      point: {
        title: "Updated Title",
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude
      }
    }

    assert_redirected_to dashboard_point_path(point)
    point.reload

    # Photos should be preserved
    assert_equal initial_photo_count, point.photos.count
    assert_equal "Updated Title", point.title
  end

  test "should add new photos to existing ones" do
    sign_in @user

    # Create a point that belongs to the test user
    point = @user.points.create!(
      title: "Test Point 2",
      description: "Test description 2",
      theme: themes(:esplanada_medidas_irregulares),
      portfolio: portfolios(:dau),
      latitude: 38.713889,
      longitude: -9.145833
    )

    old_photo = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    point.photos.attach(old_photo)
    initial_photo_count = point.photos.count

    # Update point with new photo
    new_photo = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    patch dashboard_point_url(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: [new_photo]
      }
    }

    assert_redirected_to dashboard_point_path(point)
    point.reload

    # Should have both photos now (old + new)
    assert_equal initial_photo_count + 1, point.photos.count
  end

  test "should remove specific photos when photo_ids_to_remove is provided" do
    sign_in @user

    # Create a point with multiple photos
    point = @user.points.create!(
      title: "Test Point 3",
      description: "Test description 3",
      theme: themes(:lixo_para_recolher),
      portfolio: portfolios(:dau),
      latitude: 38.722252,
      longitude: -9.139337
    )

    photo1 = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    photo2 = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    point.photos.attach([photo1, photo2])

    initial_photo_count = point.photos.count
    photo_to_remove_id = point.photos.first.id

    # Update point and remove one specific photo
    patch dashboard_point_url(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photo_ids_to_remove: [photo_to_remove_id]
      }
    }

    assert_redirected_to dashboard_point_path(point)
    point.reload

    # Should have one less photo
    assert_equal initial_photo_count - 1, point.photos.count
    # The specific photo should be gone
    assert_not point.photos.any? { |photo| photo.id == photo_to_remove_id }
  end

  test "should add photos and remove photos in the same update" do
    sign_in @user

    # Create a point with existing photos
    point = @user.points.create!(
      title: "Test Point 4",
      description: "Test description 4",
      theme: themes(:esplanada_medidas_irregulares),
      portfolio: portfolios(:dau),
      latitude: 38.713889,
      longitude: -9.145833
    )

    existing_photo1 = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    existing_photo2 = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    point.photos.attach([existing_photo1, existing_photo2])

    initial_photo_count = point.photos.count
    photo_to_remove_id = point.photos.first.id

    # Update point: remove one photo and add a new one
    new_photo = fixture_file_upload("test/fixtures/files/test_image.jpg", "image/jpeg")
    patch dashboard_point_url(point), params: {
      point: {
        title: point.title,
        description: point.description,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id,
        latitude: point.latitude,
        longitude: point.longitude,
        photos: [new_photo],
        photo_ids_to_remove: [photo_to_remove_id]
      }
    }

    assert_redirected_to dashboard_point_path(point)
    point.reload

    # Should have same number of photos (removed 1, added 1)
    assert_equal initial_photo_count, point.photos.count
    # The specific photo should be gone
    assert_not point.photos.any? { |photo| photo.id == photo_to_remove_id }
  end

  test "should download CSV of all points for admin" do
    sign_in @admin_user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match(/points_export_\d{8}_\d{6}\.csv/, response.headers["Content-Disposition"])
  end

  test "should download CSV of user's own points for regular user" do
    sign_in @user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match(/points_export_\d{8}_\d{6}\.csv/, response.headers["Content-Disposition"])

    # CSV should contain the user's point
    assert_includes response.body, @point.title
    assert_not_includes response.body, @other_point.title
  end

  test "should require authentication for download" do
    get download_dashboard_points_path(format: :csv)
    assert_response :unauthorized
  end

  test "CSV download should have correct headers" do
    sign_in @user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    csv_content = response.body
    lines = csv_content.split("\n")
    headers = lines.first.split(",")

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

  test "CSV download should include point data" do
    sign_in @user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    assert_includes response.body, @point.title
    assert_includes response.body, @point.description
    assert_includes response.body, @point.address
    assert_includes response.body, @point.slug
    assert_includes response.body, @user.email
  end

  test "admin CSV download should include all points" do
    sign_in @admin_user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    csv_content = response.body

    # Should contain both users' points
    assert_includes csv_content, @point.title
    assert_includes csv_content, @other_point.title
  end

  test "CSV filename should include timestamp" do
    sign_in @user

    get download_dashboard_points_path(format: :csv)

    assert_response :success
    disposition = response.headers["Content-Disposition"]

    # Check that filename contains timestamp format YYYYMMDD_HHMMSS
    assert_match(/points_export_\d{8}_\d{6}\.csv/, disposition)
  end
end
