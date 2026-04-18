require "test_helper"

class UserTest < ActiveSupport::TestCase
  def setup
    @admin_user = users(:admin_user)
    @regular_user = users(:regular_user)
  end

  test "admin field defaults to false" do
    user = User.new(email: "test@example.com", password: "password123")
    assert_equal false, user.admin
    assert_not user.admin?
  end

  test "admin field can be set to true" do
    user = User.new(email: "test@example.com", password: "password123", admin: true)
    assert user.admin?
  end

  test "admin? method returns correct value" do
    assert @admin_user.admin?
    assert_not @regular_user.admin?
  end

  test "admins scope returns only admin users" do
    admin_users = User.admins
    assert_includes admin_users, @admin_user
    assert_not_includes admin_users, @regular_user
  end

  test "non_admins scope returns only regular users" do
    regular_users = User.non_admins
    assert_includes regular_users, @regular_user
    assert_not_includes regular_users, @admin_user
  end

  test "can create admin user" do
    admin = User.create!(
      email: "newadmin@test.com",
      password: "password123",
      admin: true
    )
    assert admin.admin?
  end

  test "can promote user to admin" do
    assert_not @regular_user.admin?
    @regular_user.update!(admin: true)
    assert @regular_user.admin?
  end

  test "can demote admin to regular user" do
    assert @admin_user.admin?
    @admin_user.update!(admin: false)
    assert_not @admin_user.admin?
  end
end
