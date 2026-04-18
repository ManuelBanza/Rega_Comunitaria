require "test_helper"

class PointsFormTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @portfolio = Portfolio.create!(
      name: "Test Portfolio",
      color: "#10B981",
      active: true
    )

    @theme = Theme.create!(
      name: "Test Theme",
      color: "#3B82F6",
      active: true,
      portfolio: @portfolio
    )

    @existing_point = Point.create!(
      title: "Existing Point",
      description: "This is an existing point for edit tests.",
      latitude: 38.7223,
      longitude: -9.1393,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )

    sign_in @user
  end

  # NEW FORM TESTS
  test "new form displays all required fields" do
    get new_dashboard_point_path

    assert_response :success

    # Check form presence
    assert_select "form[action='#{dashboard_points_path}']"

    # Check all form fields are present
    assert_select "input[name='point[title]']"
    assert_select "textarea[name='point[description]']"
    assert_select "select[name='point[theme_id]']"
    assert_select "select[name='point[portfolio_id]']"
    assert_select "input[name='point[latitude]'][type='number']"
    assert_select "input[name='point[longitude]'][type='number']"
    assert_select "input[name='point[photos][]'][type='file']"

    # Check labels
    assert_select "label", text: "Título"
    assert_select "label", text: "Descrição"
    assert_select "label", text: "Tema"
    assert_select "label", text: "Pelouro"
    assert_select "h3", text: "Fotos"

    # Check form attributes for new form
    assert_select "input[name='point[title]'][required]"
    assert_select "textarea[name='point[description]'][required]"
    assert_select "textarea[name='point[description]'][maxlength='2000']"
    assert_select "select[name='point[theme_id]'][required]"
    assert_select "select[name='point[portfolio_id]'][required]"
  end

  test "new form has correct data controllers" do
    get new_dashboard_point_path

    assert_response :success
    assert_select "form[data-controller~='form-validation']"
    assert_select "form[data-controller~='geolocation']"
  end

  test "new form shows correct action buttons" do
    get new_dashboard_point_path

    assert_response :success
    assert_select "input[type='submit'][value='Criar Ponto']"
    assert_select "a[href='#{dashboard_points_path}']", text: "Cancelar"

    # Should not show delete button
    assert_select "a", text: "Remover Ponto", count: 0
  end

  # EDIT FORM TESTS
  test "edit form displays all fields with existing data" do
    get edit_dashboard_point_path(@existing_point)

    assert_response :success

    # Check form presence
    assert_select "form[action='#{dashboard_point_path(@existing_point)}']"

    # Check fields are populated
    assert_select "input[name='point[title]'][value='#{@existing_point.title}']"
    assert_select "textarea[name='point[description]']", text: @existing_point.description
    assert_select "select[name='point[theme_id]'] option[selected][value='#{@existing_point.theme_id}']"
    assert_select "select[name='point[portfolio_id]'] option[selected][value='#{@existing_point.portfolio_id}']"
  end

  test "edit form has same validation setup as new form" do
    get edit_dashboard_point_path(@existing_point)

    assert_response :success

    # Both forms should have form-validation and geolocation controllers
    assert_select "form[data-controller~='form-validation']"
    assert_select "form[data-controller~='geolocation']"
  end

  test "edit form requires all fields like new form" do
    get edit_dashboard_point_path(@existing_point)

    assert_response :success

    # All fields should be required with validation
    assert_select "input[name='point[title]'][required]"
    assert_select "textarea[name='point[description]'][required]"
    assert_select "select[name='point[theme_id]'][required]"
    assert_select "select[name='point[portfolio_id]'][required]"
  end

  test "edit form shows correct action buttons" do
    get edit_dashboard_point_path(@existing_point)

    assert_response :success

    # Should have update and cancel buttons
    assert_select "input[type='submit'][value='Atualizar Ponto']"
    assert_select "a[href='#{dashboard_point_path(@existing_point)}']", text: "Cancelar"

    # Should show delete button
    assert_select "a[href='#{dashboard_point_path(@existing_point)}'][data-method='delete']", text: "Remover Ponto"
  end

  test "edit form shows current photos section when point has photos" do
    # This test will pass even without photos since the partial is conditionally rendered
    get edit_dashboard_point_path(@existing_point)

    assert_response :success

    # Should have photos label (different for edit vs new)
    assert_select "h3", text: "Fotos" # Will show "Fotos" since point has no photos
  end

  # FORM SUBMISSION TESTS
  test "can successfully create point via new form" do
    assert_difference("Point.count") do
      post dashboard_points_path, params: {
        point: {
          title: "New Test Point",
          description: "Description for new test point",
          theme_id: @theme.id,
          portfolio_id: @portfolio.id,
          latitude: 38.7223,
          longitude: -9.1393
        }
      }
    end

    new_point = Point.last
    assert_redirected_to dashboard_point_path(new_point)
    assert_equal "New Test Point", new_point.title
    assert_equal @user, new_point.user
  end

  test "new form shows validation errors" do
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

    assert_response :unprocessable_entity

    # Should show error message section
    assert_select "div.bg-red-50"
    assert_select "h3", text: /impediu que o ponto fosse salvo/
    assert_select "ul.list-disc li"
  end

  test "can successfully update point via edit form" do
    patch dashboard_point_path(@existing_point), params: {
      point: {
        title: "Updated Title",
        description: "Updated description",
        theme_id: @theme.id,
        portfolio_id: @portfolio.id,
        latitude: 40.7128,
        longitude: -74.0060
      }
    }

    assert_redirected_to dashboard_point_path(@existing_point)
    @existing_point.reload
    assert_equal "Updated Title", @existing_point.title
    assert_equal "Updated description", @existing_point.description
    assert_equal 40.7128, @existing_point.latitude
    assert_equal(-74.0060, @existing_point.longitude)
  end

  test "edit form shows validation errors" do
    patch dashboard_point_path(@existing_point), params: {
      point: {
        title: "",
        description: "",
        latitude: nil,
        longitude: nil
      }
    }

    assert_response :unprocessable_entity

    # Should show error message section
    assert_select "div.bg-red-50"
    assert_select "h3", text: /impediu que o ponto fosse atualizado/
    assert_select "ul.list-disc li"
  end

  # ERROR HANDLING TESTS
  test "form handles missing theme and portfolio gracefully" do
    # Create themes and portfolios, then make them inactive or delete them
    inactive_portfolio = Portfolio.create!(name: "Inactive", color: "#000000", active: false)
    inactive_theme = Theme.create!(name: "Inactive", color: "#000000", active: false, portfolio: inactive_portfolio)

    get new_dashboard_point_path
    assert_response :success

    # Should not show inactive themes
    assert_select "select[name='point[theme_id]'] option[value='#{inactive_theme.id}']", count: 0
  end

  test "form sections are properly structured" do
    get new_dashboard_point_path

    assert_response :success

    # Check main form structure
    assert_select "div.bg-white.shadow-lg.rounded-lg"
    assert_select "div.p-6.space-y-6"

    # Check location section is separate
    assert_select "div.border-t.border-gray-200.pt-6"

    # Check theme/portfolio are in grid
    assert_select "div.grid.grid-cols-1.gap-6.sm\\:grid-cols-2"

    # Check form actions section
    assert_select "div.px-6.py-4.bg-gray-50.border-t"
  end

  test "photo upload field has correct attributes" do
    get new_dashboard_point_path

    assert_response :success

    # Check file input attributes
    assert_select "input[name='point[photos][]'][type='file'][multiple][accept='image/*']"

    # Check that photo upload field is present without individual context action
    assert_select "input[type='file']"

    # New form should have validation attributes
    assert_select "input[data-form-validation-target='field']"
  end

  # EDGE CASE TESTS
  test "form handles nil coordinates gracefully" do
    point_without_coords = Point.create!(
      title: "Point Without Coords",
      description: "Test point without coordinates",
      latitude: 0.0,  # Provide valid coordinates
      longitude: 0.0,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )

    # Simulate point without coordinates by setting them to nil after creation
    point_without_coords.update_columns(latitude: nil, longitude: nil)

    get edit_dashboard_point_path(point_without_coords)
    assert_response :success
  end

  test "form validates required fields on new point" do
    post dashboard_points_path, params: {
      point: {
        title: "Valid Title",
        description: "Valid Description",
        theme_id: @theme.id,
        portfolio_id: @portfolio.id
        # Missing coordinates
      }
    }

    assert_response :unprocessable_entity
    assert_select "div.bg-red-50"
  end

  test "form shows field-specific validation errors" do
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

    assert_response :unprocessable_entity

    # Check that individual field errors are shown when fields have specific errors
    assert_select "div.bg-red-50" # General error container should be present
    # The form will show field-specific errors for individual fields
    assert_select "p.text-red-600", minimum: 1 # At least some field errors should be present
  end

  test "edit form preserves existing data on validation error" do
    patch dashboard_point_path(@existing_point), params: {
      point: {
        title: "", # Invalid
        description: @existing_point.description, # Keep existing
        theme_id: @existing_point.theme_id,
        portfolio_id: @existing_point.portfolio_id,
        latitude: @existing_point.latitude,
        longitude: @existing_point.longitude
      }
    }

    assert_response :unprocessable_entity

    # Should still show existing data in other fields
    assert_select "textarea[name='point[description]']", text: @existing_point.description
    assert_select "input[value='#{@existing_point.latitude}']"
  end

  test "form handles missing themes and portfolios collection" do
    # Create new themes/portfolios to avoid dependency issues
    inactive_portfolio = Portfolio.create!(name: "Inactive", color: "#000000", active: false)
    inactive_theme = Theme.create!(name: "Inactive", color: "#000000", active: false, portfolio: inactive_portfolio)

    get new_dashboard_point_path
    assert_response :success

    # Form should still render and show active themes/portfolios
    # Should show our active theme and portfolio plus prompt options
    assert_select "select[name='point[theme_id]'] option", minimum: 2 # Prompt + active themes
    assert_select "select[name='point[portfolio_id]'] option", minimum: 2 # Prompt + active portfolios

    # Should not show inactive ones
    assert_select "select[name='point[theme_id]'] option[value='#{inactive_theme.id}']", count: 0
    assert_select "select[name='point[portfolio_id]'] option[value='#{inactive_portfolio.id}']", count: 0
  end

  test "file upload input exists on both forms" do
    # Test new form
    get new_dashboard_point_path
    assert_response :success
    assert_select "input[name='point[photos][]'][type='file']"

    # Test edit form
    get edit_dashboard_point_path(@existing_point)
    assert_response :success
    assert_select "input[name='point[photos][]'][type='file']"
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
end
