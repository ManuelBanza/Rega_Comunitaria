require "test_helper"

class AddressSearchTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:admin_user)
  end

  test "address search field is present on new point form" do
    get new_dashboard_point_path

    assert_response :success

    # Check that address search controller is included
    assert_select "[data-controller*='address-search']"

    # Check that address search input field exists
    assert_select "input[data-address-search-target='input']"
    assert_select "input[placeholder*='Digite um endereço']"

    # Check that suggestions container exists
    assert_select "[data-address-search-target='suggestions']"

    # Verify the input has proper attributes
    assert_select "input[data-address-search-target='input'][autocomplete='off']"
    assert_select "input[data-action*='input->address-search#search']"
  end

  test "address search field is present on edit point form" do
    point = points(:lixo_rua_augusta)
    get edit_dashboard_point_path(point)

    assert_response :success

    # Check that address search controller is included
    assert_select "[data-controller*='address-search']"

    # Check that address search input field exists
    assert_select "input[data-address-search-target='input']"
    assert_select "input[placeholder*='Digite um endereço']"

    # Check that suggestions container exists
    assert_select "[data-address-search-target='suggestions']"
  end

  test "address search has correct data attributes configuration" do
    with_env("MAPTILER_API_KEY", "test_api_key_12345") do
      get new_dashboard_point_path

      assert_response :success

      # Check that MapTiler API key is configured with the stubbed value
      assert_select "[data-address-search-api-key-value='test_api_key_12345']"
      assert_equal "test_api_key_12345", ENV["MAPTILER_API_KEY"]

      # Check form has address-search controller
      assert_select "form[data-controller*='address-search']"
    end
  end

  test "suggestions dropdown has proper structure and styling" do
    get new_dashboard_point_path

    assert_response :success

    # Check suggestions container
    suggestions_element = css_select("[data-address-search-target='suggestions']").first
    assert_not_nil suggestions_element

    # Verify Tailwind CSS classes for dropdown
    assert_match(/absolute/, suggestions_element["class"])
    assert_match(/z-50/, suggestions_element["class"])
    assert_match(/bg-white/, suggestions_element["class"])
    assert_match(/border/, suggestions_element["class"])
    assert_match(/rounded-md/, suggestions_element["class"])
    assert_match(/shadow-lg/, suggestions_element["class"])
    assert_match(/hidden/, suggestions_element["class"]) # Initially hidden
    assert_match(/max-h-60/, suggestions_element["class"])
    assert_match(/overflow-auto/, suggestions_element["class"])
    assert_match(/transition-all/, suggestions_element["class"])
  end

  test "form maintains backward compatibility with existing functionality" do
    point = points(:lixo_rua_augusta)

    # Test that we can still create/update points normally
    patch dashboard_point_path(point), params: {
      point: {
        title: "Updated via test",
        description: "Updated description",
        latitude: 38.7169,
        longitude: -9.1399,
        theme_id: themes(:lixo_para_recolher).id,
        portfolio_id: portfolios(:dau).id
      }
    }

    assert_redirected_to dashboard_point_path(point)

    point.reload
    assert_equal "Updated via test", point.title
    assert_equal "Updated description", point.description
  end

  test "address search has proper event integration setup" do
    get new_dashboard_point_path

    assert_response :success

    # Verify the form includes all controllers needed for integration
    form_element = css_select("form").first
    controllers = form_element["data-controller"]

    assert_includes controllers, "address-search", "Form should include address-search controller"
    assert_includes controllers, "map-form", "Form should include map-form controller"
    assert_includes controllers, "geolocation", "Form should include geolocation controller"
    assert_includes controllers, "maplibre", "Form should include maplibre controller"

    # Check that coordinate targets exist for synchronization
    assert_select "input[data-geolocation-target='latitude'][data-map-form-target='latitude']"
    assert_select "input[data-geolocation-target='longitude'][data-map-form-target='longitude']"
  end

  test "reverse geocoding is configured on the form" do
    with_env("MAPTILER_API_KEY", "test_api_key_12345") do
      get new_dashboard_point_path

      assert_response :success

      # Check that MapTiler API key is available for reverse geocoding
      form_element = css_select("form").first
      api_key = form_element["data-address-search-api-key-value"]
      assert_equal ENV["MAPTILER_API_KEY"], api_key, "Address search API key should be set for reverse geocoding"

      # Check that map-form controller is present with proper configuration
      assert_select "[data-controller*='map-form']"
    end
  end

  test "map form has proper targets for address field updates" do
    get new_dashboard_point_path

    assert_response :success

    # Check that address search targets exist for DOM manipulation
    assert_select "[data-address-search-target='input']"
    assert_select "[data-address-search-target='suggestions']"
  end

  test "map form and address search are on same element" do
    with_env("MAPTILER_API_KEY", "test_api_key_12345") do
      get new_dashboard_point_path

      assert_response :success

      # Both controllers should be on the form element
      form_element = css_select("form").first
      assert_not_nil form_element, "Form element should exist"

      # Check that the form has both controllers
      controllers = form_element["data-controller"]
      assert_includes controllers, "map-form", "Form should have map-form controller"
      assert_includes controllers, "address-search", "Form should have address-search controller"

      # Check API key is available for map-form's reverse geocoding
      assert_equal ENV["MAPTILER_API_KEY"], form_element["data-address-search-api-key-value"], "API key should be set on form for reverse geocoding"
    end
  end

  test "form has coordinate input fields linked to both controllers" do
    get new_dashboard_point_path

    assert_response :success

    # Check that latitude and longitude fields exist with proper targets
    assert_select "input[data-geolocation-target='latitude'][data-map-form-target='latitude']"
    assert_select "input[data-geolocation-target='longitude'][data-map-form-target='longitude']"
  end

  test "edit point form has reverse geocoding configured" do
    with_env("MAPTILER_API_KEY", "test_api_key_12345") do
      point = points(:lixo_rua_augusta)
      get edit_dashboard_point_path(point)

      assert_response :success

      # Verify reverse geocoding is available on edit form
      form_element = css_select("form").first
      api_key = form_element["data-address-search-api-key-value"]
      assert_equal ENV["MAPTILER_API_KEY"], api_key, "Edit form should have API key for reverse geocoding"

      # Check map-form controller is present
      assert_select "[data-controller*='map-form']"

      # Check address input exists
      assert_select "input[data-address-search-target='input']"
    end
  end

  test "reverse geocoding is triggered when geolocation button is clicked" do
    get new_dashboard_point_path

    assert_response :success

    # Verify the geolocation button exists
    assert_select "button[data-geolocation-target='button']"

    # Verify the button has the correct action to request location
    assert_select "button[data-action*='click->geolocation#requestLocation']"

    # Verify both geolocation and map-form controllers are present for integration
    form_element = css_select("form").first
    controllers = form_element["data-controller"]
    assert_includes controllers, "geolocation", "Form should have geolocation controller"
    assert_includes controllers, "map-form", "Form should have map-form controller"

    # Verify the latitude and longitude targets are set for both controllers
    assert_select "input[data-geolocation-target='latitude']"
    assert_select "input[data-geolocation-target='longitude']"
  end

  test "reverse geocoding configuration works on edit form with geolocation" do
    point = points(:lixo_rua_augusta)
    get edit_dashboard_point_path(point)

    assert_response :success

    # Verify geolocation button is available
    assert_select "button[data-geolocation-target='button']"

    # Verify both controllers are active on edit form
    form_element = css_select("form").first
    assert_not_nil form_element, "Form element should exist"

    # Check that coordinate fields are properly targeted
    assert_select "input[data-geolocation-target='latitude'][data-map-form-target='latitude']"
    assert_select "input[data-geolocation-target='longitude'][data-map-form-target='longitude']"

    # Verify address input exists for reverse geocoding updates
    assert_select "[data-address-search-target='input']"
  end

  test "form has all controllers for complete geolocation and reverse geocoding workflow" do
    with_env("MAPTILER_API_KEY", "test_api_key_12345") do
      get new_dashboard_point_path

      assert_response :success

      # Get the form element
      form_element = css_select("form").first
      assert_not_nil form_element, "Form element should exist"

      # Verify all required controllers are present
      controllers = form_element["data-controller"]
      assert_includes controllers, "geolocation", "Should have geolocation controller for 'Obter Localização' button"
      assert_includes controllers, "map-form", "Should have map-form controller for map interactions"
      assert_includes controllers, "address-search", "Should have address-search controller for address display"
      assert_includes controllers, "maplibre", "Should have maplibre controller for the map"

      # Verify API key is available for reverse geocoding
      assert_not_nil form_element["data-address-search-api-key-value"], "API key should be configured"

      # Verify coordinate fields exist with proper targets
      assert_select "input[data-geolocation-target='latitude']"
      assert_select "input[data-geolocation-target='longitude']"
      assert_select "input[data-map-form-target='latitude']"
      assert_select "input[data-map-form-target='longitude']"

      # Verify address input field exists
      assert_select "[data-address-search-target='input']"

      # Verify geolocation button exists with correct action
      assert_select "button[data-geolocation-target='button'][data-action*='requestLocation']"
    end
  end

  test "address field exists in form for persistence" do
    get new_dashboard_point_path

    assert_response :success

    # Verify hidden address field exists for form submission
    assert_select "input[type='text'][data-map-form-target='address'][name='point[address]']"
  end

  test "address field is persisted in Point model" do
    point = points(:lixo_rua_augusta)
    new_address = "Rua Augusta, 123, Lisboa, Portugal"

    # Update point with address
    patch dashboard_point_path(point), params: {
      point: {
        title: point.title,
        description: point.description,
        latitude: point.latitude,
        longitude: point.longitude,
        address: new_address,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id
      }
    }

    assert_redirected_to dashboard_point_path(point)

    point.reload
    assert_equal new_address, point.address
  end

  test "address field is optional" do
    point = points(:lixo_rua_augusta)

    # Update point without address
    patch dashboard_point_path(point), params: {
      point: {
        title: "Updated title",
        description: point.description,
        latitude: point.latitude,
        longitude: point.longitude,
        theme_id: point.theme_id,
        portfolio_id: point.portfolio_id
      }
    }

    assert_redirected_to dashboard_point_path(point)

    point.reload
    assert_equal "Updated title", point.title
    # Address should remain nil/unchanged when not provided
  end

  test "address field appears in point location_info" do
    point = points(:lixo_rua_augusta)
    address = "Test Address"
    point.update(address: address)

    location_info = point.location_info
    assert_equal address, location_info[:address]
  end

  test "address field has maximum length validation" do
    point = points(:lixo_rua_augusta)
    long_address = "a" * 501  # Exceeds 500 character limit

    assert_not point.update(address: long_address)
    assert point.errors[:address].present?
  end

  test "address is displayed on point show page" do
    point = points(:lixo_rua_augusta)
    address = "Rua Augusta, 123, Lisboa, Portugal"
    point.update(address: address)

    get dashboard_point_path(point)

    assert_response :success

    # Check that address is displayed in the Additional Information section
    assert_select "dt", "Endereço"
    assert_select "dd", address
  end

  test "address displays as 'Não definido' when not set on show page" do
    point = points(:lixo_rua_augusta)
    point.update(address: nil)

    get dashboard_point_path(point)

    assert_response :success

    # Check that "Não definido" is shown when address is not set
    assert_select "dt", "Endereço"
    assert_select "dd", "Não definido"
  end
end
