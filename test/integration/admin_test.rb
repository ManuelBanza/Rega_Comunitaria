require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  def setup
    @admin_user = users(:admin_user)
    @regular_user = users(:regular_user)
  end

  test "admin user can access avo dashboard" do
    sign_in @admin_user
    get "/avo"
    # Should not be redirected to login
    assert_not_equal "/users/sign_in", response.location&.gsub("http://www.example.com", "")
  end

  test "admin user can access avo points dashboard" do
    sign_in @admin_user
    get "/avo/resources/points"

    assert_response :success
  end

  test "regular user cannot access avo dashboard" do
    sign_in @regular_user
    get "/avo"
    assert_redirected_to "/users/sign_in"
  end

  test "unauthenticated user cannot access avo dashboard" do
    get "/avo"
    assert_redirected_to "/users/sign_in"
  end

  test "user promoted to admin gains avo access" do
    sign_in @regular_user

    # Initially blocked
    get "/avo"
    assert_redirected_to "/users/sign_in"

    # Promote to admin
    @regular_user.update!(admin: true)

    # Now has access
    get "/avo"
    assert_not_equal "/users/sign_in", response.location&.gsub("http://www.example.com", "")
  end

  test "user demoted from admin loses avo access" do
    sign_in @admin_user

    # Initially has access
    get "/avo"
    assert_not_equal "/users/sign_in", response.location&.gsub("http://www.example.com", "")

    # Remove admin status
    @admin_user.update!(admin: false)

    # Now blocked
    get "/avo"
    assert_redirected_to "/users/sign_in"
  end
end
