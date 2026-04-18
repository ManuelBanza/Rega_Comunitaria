require "test_helper"

class ThemeTest < ActiveSupport::TestCase
  def setup
    @valid_attributes = {
      name: "Test Theme",
      description: "A test theme for testing",
      color: "#FF0000",
      active: true,
      portfolio: portfolios(:dep)
    }
  end

  # Basic validation tests
  test "should be valid with valid attributes" do
    theme = Theme.new(@valid_attributes)
    assert theme.valid?, "Theme should be valid: #{theme.errors.full_messages}"
  end

  test "should require name" do
    theme = Theme.new(@valid_attributes.except(:name))
    assert_not theme.valid?
    assert_includes theme.errors[:name], "não pode estar em branco"
  end

  test "should validate name length" do
    theme = Theme.new(@valid_attributes.merge(name: "a" * 101))
    assert_not theme.valid?
    assert_includes theme.errors[:name], "é demasiado grande (o máximo é de 100 caracteres)"
  end

  test "should validate name uniqueness case insensitive" do
    Theme.create!(@valid_attributes)

    duplicate = Theme.new(@valid_attributes.merge(name: @valid_attributes[:name].upcase))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "não está disponível"
  end

  test "should validate description length" do
    theme = Theme.new(@valid_attributes.merge(description: "a" * 501))
    assert_not theme.valid?
    assert_includes theme.errors[:description], "é demasiado grande (o máximo é de 500 caracteres)"
  end

  test "should validate color format" do
    valid_colors = ["#FF0000", "#123ABC", "#abcdef", "FF0000", "123ABC", "abcdef"]
    invalid_colors = ["#GG0000", "#12345", "#1234567", "red"]

    valid_colors.each do |color|
      theme = Theme.new(@valid_attributes.merge(color: color))
      assert theme.valid?, "Color '#{color}' should be valid"
    end

    invalid_colors.each do |color|
      theme = Theme.new(@valid_attributes.merge(color: color))
      assert_not theme.valid?, "Color '#{color}' should be invalid"
      assert_includes theme.errors[:color], "must be a valid hex color code"
    end
  end

  test "should allow blank color" do
    theme = Theme.new(@valid_attributes.merge(color: nil))
    assert theme.valid?, "Theme should be valid with blank color"

    theme = Theme.new(@valid_attributes.merge(color: ""))
    assert theme.valid?, "Theme should be valid with empty color"
  end

  test "should validate active inclusion" do
    theme = Theme.new(@valid_attributes.merge(active: true))
    assert theme.valid?

    theme = Theme.new(@valid_attributes.merge(active: false))
    assert theme.valid?
  end

  # Callback tests
  test "should normalize name on validation" do
    theme = Theme.new(@valid_attributes.merge(name: "  test theme  "))
    theme.valid?
    assert_equal "test theme", theme.name
  end

  test "should normalize color on validation" do
    theme = Theme.new(@valid_attributes.merge(color: "ff0000"))
    theme.valid?
    assert_equal "#FF0000", theme.color

    theme = Theme.new(@valid_attributes.merge(color: "#abc123"))
    theme.valid?
    assert_equal "#ABC123", theme.color
  end

  # Scope tests
  test "active scope should return only active themes" do
    active_theme = Theme.create!(@valid_attributes.merge(name: "Active #{SecureRandom.hex(4)}"))
    inactive_theme = Theme.create!(@valid_attributes.merge(name: "Inactive #{SecureRandom.hex(4)}", active: false))

    active_themes = Theme.active
    assert_includes active_themes, active_theme
    assert_not_includes active_themes, inactive_theme
  end

  test "inactive scope should return only inactive themes" do
    active_theme = Theme.create!(@valid_attributes.merge(name: "Active #{SecureRandom.hex(4)}"))
    inactive_theme = Theme.create!(@valid_attributes.merge(name: "Inactive #{SecureRandom.hex(4)}", active: false))

    inactive_themes = Theme.inactive
    assert_not_includes inactive_themes, active_theme
    assert_includes inactive_themes, inactive_theme
  end

  test "ordered scope should return themes ordered by name" do
    theme_z = Theme.create!(@valid_attributes.merge(name: "ZZZZ Test #{SecureRandom.hex(4)}"))
    theme_a = Theme.create!(@valid_attributes.merge(name: "AAAA Test #{SecureRandom.hex(4)}"))
    Theme.create!(@valid_attributes.merge(name: "MMMM Test #{SecureRandom.hex(4)}"))

    # Filter to just our test themes
    ordered_themes = Theme.where("name LIKE ?", "%Test %").ordered
    assert_equal theme_a, ordered_themes.first
    assert_equal theme_z, ordered_themes.last
  end

  # Class method tests
  test "for_select should return active themes as name-id pairs" do
    active_theme = Theme.create!(@valid_attributes.merge(name: "Active Theme #{SecureRandom.hex(4)}"))
    inactive_theme = Theme.create!(@valid_attributes.merge(name: "Inactive Theme #{SecureRandom.hex(4)}", active: false))

    select_options = Theme.for_select

    assert_includes select_options, [active_theme.name, active_theme.id]
    assert_not_includes select_options, [inactive_theme.name, inactive_theme.id]
  end

  # Instance method tests
  test "points_count should return correct count" do
    theme = Theme.create!(@valid_attributes.merge(name: "Count Test #{SecureRandom.hex(4)}"))
    assert_equal 0, theme.points_count

    # This would require Point model to be fully set up with associations
    # For now, we'll test that the method exists and returns a number
    assert theme.points_count.is_a?(Integer)
  end

  test "active_status should return correct status" do
    active_theme = Theme.create!(@valid_attributes.merge(name: "Active Status #{SecureRandom.hex(4)}"))
    assert_equal "Active", active_theme.active_status

    inactive_theme = Theme.create!(@valid_attributes.merge(name: "Inactive Status #{SecureRandom.hex(4)}", active: false))
    assert_equal "Inactive", inactive_theme.active_status
  end

  test "display_name should return name" do
    test_name = "Display Test #{SecureRandom.hex(4)}"
    theme = Theme.create!(@valid_attributes.merge(name: test_name))
    assert_equal theme.name, theme.display_name
  end

  test "can_be_deleted should return true when no points exist" do
    theme = Theme.create!(@valid_attributes.merge(name: "Delete Test #{SecureRandom.hex(4)}"))
    assert theme.can_be_deleted?
  end

  test "toggle_active! should switch active status" do
    theme = Theme.create!(@valid_attributes.merge(name: "Toggle Test #{SecureRandom.hex(4)}", active: true))

    theme.toggle_active!
    assert_not theme.active?

    theme.toggle_active!
    assert theme.active?
  end

  # Association tests
  test "should have points association" do
    theme = Theme.create!(@valid_attributes.merge(name: "Association Test #{SecureRandom.hex(4)}"))
    assert_respond_to theme, :points
  end

  test "should restrict deletion when points exist" do
    theme = Theme.create!(@valid_attributes.merge(name: "Restrict Test #{SecureRandom.hex(4)}"))

    # Create a user first
    user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    # Use the same portfolio as the theme
    portfolio = theme.portfolio

    # Create a point associated with the theme
    point = Point.create!(
      title: "Test Point",
      description: "Test point description",
      user: user,
      theme: theme,
      portfolio: portfolio,
      latitude: 38.7223,
      longitude: -9.1393
    )

    assert_raises(ActiveRecord::DeleteRestrictionError) do
      theme.destroy
    end

    # Should be able to delete after removing points
    point.destroy
    assert theme.destroy
  end

  # Edge cases
  test "should handle nil color gracefully" do
    theme = Theme.create!(@valid_attributes.merge(name: "Nil Color #{SecureRandom.hex(4)}", color: nil))
    assert_nil theme.color
    assert theme.valid?
  end

  test "should handle empty strings" do
    theme = Theme.new(@valid_attributes.merge(name: "", description: ""))
    assert_not theme.valid?
    assert_includes theme.errors[:name], "não pode estar em branco"
  end

  test "should handle very long valid names" do
    long_name = "A" * 100  # Exactly at the limit
    theme = Theme.new(@valid_attributes.merge(name: long_name))
    assert theme.valid?
  end

  test "should handle special characters in name" do
    special_names = ["Café & Restaurant", "Art-istic", "Food/Drink", "Theme #1"]

    special_names.each_with_index do |name, index|
      theme = Theme.create!(@valid_attributes.merge(name: "#{name} #{index} #{SecureRandom.hex(4)}"))
      assert theme.valid?, "Name '#{name}' should be valid"
    end
  end

  test "name normalization should handle various cases" do
    test_cases = [
      {input: "test theme", expected: "test theme"},
      {input: "TEST THEME", expected: "TEST THEME"},
      {input: "test-theme", expected: "test-theme"},
      {input: "test_theme", expected: "test_theme"},
      {input: "  spaced  theme  ", expected: "spaced  theme"}
    ]

    test_cases.each_with_index do |test_case, index|
      theme = Theme.new(@valid_attributes.merge(name: test_case[:input], portfolio: portfolios(:dep)))
      theme.valid?
      assert_equal test_case[:expected], theme.name, "Failed for input: '#{test_case[:input]}'"
    end
  end

  test "color normalization should handle various formats" do
    test_cases = [
      {input: "ff0000", expected: "#FF0000"},
      {input: "#ff0000", expected: "#FF0000"},
      {input: "ABC123", expected: "#ABC123"},
      {input: "#abc123", expected: "#ABC123"}
    ]

    test_cases.each do |test_case|
      theme = Theme.new(@valid_attributes.merge(color: test_case[:input]))
      theme.valid?
      assert_equal test_case[:expected], theme.color, "Failed for input: '#{test_case[:input]}'"
    end
  end

  teardown do
    # Delete points first to avoid foreign key constraint issues
    Point.destroy_all if defined?(Point)
    # Delete themes that don't have any restriction issues
    Theme.all.find_each do |theme|
      theme.destroy
    rescue ActiveRecord::DeleteRestrictionError
      # Skip themes that have points (from seed data)
    end
    User.destroy_all if defined?(User)
    if defined?(Portfolio)
      Portfolio.all.find_each do |portfolio|
        portfolio.destroy
      rescue ActiveRecord::DeleteRestrictionError
        # Skip portfolios that have points (from seed data)
      end
    end
  end
end
