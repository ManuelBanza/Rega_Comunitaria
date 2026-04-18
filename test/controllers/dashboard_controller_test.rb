require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    user = User.create!(
      email: "test@example.com",
      password: "password",
      password_confirmation: "password"
    )

    post user_session_path, params: {
      user: {
        email: user.email,
        password: "password"
      }
    }

    get dashboard_url
    assert_response :success
  end
end
