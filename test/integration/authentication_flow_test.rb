require "test_helper"

class AuthenticationFlowTest < ActionDispatch::IntegrationTest
  test "should load home page successfully" do
    get root_path
    assert_response :success
    assert_select "a", text: /MEPA/
  end

  test "should load sign in page successfully" do
    get new_user_session_path
    assert_response :success
    assert_select "h2", text: "Sign in to your account"
  end

  test "should load sign up page successfully" do
    get new_user_registration_path
    assert_response :success
    assert_select "h2", text: "Create your account"
  end

  test "should redirect dashboard when not authenticated" do
    get dashboard_path
    assert_redirected_to new_user_session_path
  end

  test "should allow user registration" do
    assert_difference "User.count", 1 do
      post user_registration_path, params: {
        user: {
          email: "test@example.com",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success
    assert_select "h1", text: "Bem-vindo ao Dashboard!"
  end

  test "should allow user sign in" do
    user = User.create!(
      email: "signin_test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    post user_session_path, params: {
      user: {
        email: user.email,
        password: "password123"
      }
    }

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success
    assert_select "h1", text: "Bem-vindo ao Dashboard!"
  end

  test "should load password reset page" do
    get new_user_password_path
    assert_response :success
    assert_select "h2", text: "Forgot your password?"
  end

  test "should load invitation form when authenticated" do
    user = User.create!(
      email: "inviter@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    sign_in user
    get new_user_invitation_path
    assert_response :success
    assert_select "h2", text: "Send an invitation"
  end

  test "shared links should render without error" do
    get new_user_session_path
    assert_response :success

    # Test that the shared links partial renders correctly
    assert_select "div", class: /mt-6/
  end

  test "shared links render without errors on authentication pages" do
    # Test sign in page
    get new_user_session_path
    assert_response :success
    assert_select "div.mt-6", count: 1

    # Test sign up page
    get new_user_registration_path
    assert_response :success
    assert_select "div.mt-6", count: 1

    # Test password reset page
    get new_user_password_path
    assert_response :success
    assert_select "div.mt-6", count: 1
  end

  test "complete user registration and sign in flow works end to end" do
    # Test full registration flow
    get new_user_registration_path
    assert_response :success
    assert_select "h2", text: "Create your account"

    # Submit registration
    assert_difference "User.count", 1 do
      post user_registration_path, params: {
        user: {
          email: "endtoend@example.com",
          password: "password123",
          password_confirmation: "password123"
        }
      }
    end

    # Should be signed in and redirected to dashboard
    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success
    assert_select "h1", text: "Bem-vindo ao Dashboard!"

    # Sign out
    delete destroy_user_session_path
    assert_redirected_to root_path
    follow_redirect!

    # Should now see sign in/up links
    assert_select "a[href='/users/sign_in']", text: "Sign in"
    assert_select "a[href='/users/sign_up']", text: "Sign up"

    # Test sign in with created user
    post user_session_path, params: {
      user: {
        email: "endtoend@example.com",
        password: "password123"
      }
    }

    assert_redirected_to dashboard_path
    follow_redirect!
    assert_response :success
    assert_select "p", text: "Olá, endtoend@example.com"
  end

  test "shared links partial renders without sessionable error" do
    # This test specifically checks for the bug we fixed
    get new_user_registration_path
    assert_response :success

    # The page should load without any Devise::Mapping errors
    assert_no_match(/sessionable/, response.body)
    assert_select "div.mt-6", count: 1

    # Should have proper links in the shared section
    assert_select "div.mt-6 a", minimum: 1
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
