require "test_helper"

class PortfolioTest < ActiveSupport::TestCase
  def setup
    @valid_attributes = {
      name: "Test Portfolio",
      description: "A test portfolio for testing",
      color: "#00FF00",
      active: true
    }
  end

  # Basic validation tests
  test "should be valid with valid attributes" do
    portfolio = Portfolio.new(@valid_attributes)
    assert portfolio.valid?, "Portfolio should be valid: #{portfolio.errors.full_messages}"
  end

  test "should require name" do
    portfolio = Portfolio.new(@valid_attributes.except(:name))
    assert_not portfolio.valid?
    assert_includes portfolio.errors[:name], "não pode estar em branco"
  end

  test "should validate name length" do
    portfolio = Portfolio.new(@valid_attributes.merge(name: "a" * 101))
    assert_not portfolio.valid?
    assert_includes portfolio.errors[:name], "é demasiado grande (o máximo é de 100 caracteres)"
  end

  test "should validate name uniqueness case insensitive" do
    Portfolio.create!(@valid_attributes)

    duplicate = Portfolio.new(@valid_attributes.merge(name: @valid_attributes[:name].upcase))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:name], "não está disponível"
  end

  test "should validate description length" do
    portfolio = Portfolio.new(@valid_attributes.merge(description: "a" * 501))
    assert_not portfolio.valid?
    assert_includes portfolio.errors[:description], "é demasiado grande (o máximo é de 500 caracteres)"
  end

  test "should validate color format" do
    valid_colors = ["#FF0000", "#123ABC", "#abcdef", "FF0000", "123ABC", "abcdef"]
    invalid_colors = ["#GG0000", "#12345", "#1234567", "red"]

    valid_colors.each do |color|
      portfolio = Portfolio.new(@valid_attributes.merge(color: color))
      assert portfolio.valid?, "Color '#{color}' should be valid"
    end

    invalid_colors.each do |color|
      portfolio = Portfolio.new(@valid_attributes.merge(color: color))
      assert_not portfolio.valid?, "Color '#{color}' should be invalid"
      assert_includes portfolio.errors[:color], "must be a valid hex color code"
    end
  end

  test "should allow blank color" do
    portfolio = Portfolio.new(@valid_attributes.merge(color: nil))
    assert portfolio.valid?, "Portfolio should be valid with blank color"

    portfolio = Portfolio.new(@valid_attributes.merge(color: ""))
    assert portfolio.valid?, "Portfolio should be valid with empty color"
  end

  test "should validate active inclusion" do
    portfolio = Portfolio.new(@valid_attributes.merge(active: true))
    assert portfolio.valid?

    portfolio = Portfolio.new(@valid_attributes.merge(active: false))
    assert portfolio.valid?
  end

  # Callback tests
  test "should normalize name on validation" do
    portfolio = Portfolio.new(@valid_attributes.merge(name: "  test portfolio  "))
    portfolio.valid?
    assert_equal "test portfolio", portfolio.name
  end

  test "should normalize color on validation" do
    portfolio = Portfolio.new(@valid_attributes.merge(color: "00ff00"))
    portfolio.valid?
    assert_equal "#00FF00", portfolio.color

    portfolio = Portfolio.new(@valid_attributes.merge(color: "#def456"))
    portfolio.valid?
    assert_equal "#DEF456", portfolio.color
  end

  # Scope tests
  test "active scope should return only active portfolios" do
    active_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Active #{SecureRandom.hex(4)}"))
    inactive_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Inactive #{SecureRandom.hex(4)}", active: false))

    active_portfolios = Portfolio.active
    assert_includes active_portfolios, active_portfolio
    assert_not_includes active_portfolios, inactive_portfolio
  end

  test "inactive scope should return only inactive portfolios" do
    active_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Active #{SecureRandom.hex(4)}"))
    inactive_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Inactive #{SecureRandom.hex(4)}", active: false))

    inactive_portfolios = Portfolio.inactive
    assert_not_includes inactive_portfolios, active_portfolio
    assert_includes inactive_portfolios, inactive_portfolio
  end

  test "ordered scope should return portfolios ordered by name" do
    portfolio_z = Portfolio.create!(@valid_attributes.merge(name: "Zebra Portfolio #{SecureRandom.hex(4)}"))
    portfolio_a = Portfolio.create!(@valid_attributes.merge(name: "Apple Portfolio #{SecureRandom.hex(4)}"))
    portfolio_m = Portfolio.create!(@valid_attributes.merge(name: "Monkey Portfolio #{SecureRandom.hex(4)}"))

    ordered_portfolios = Portfolio.ordered.where(id: [portfolio_a.id, portfolio_m.id, portfolio_z.id])
    assert_equal portfolio_a, ordered_portfolios.first
    assert_equal portfolio_z, ordered_portfolios.last
  end

  # Class method tests
  test "for_select should return active portfolios as name-id pairs" do
    active_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Active Portfolio #{SecureRandom.hex(4)}"))
    inactive_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Inactive Portfolio #{SecureRandom.hex(4)}", active: false))

    select_options = Portfolio.for_select

    assert_includes select_options, [active_portfolio.name, active_portfolio.id]
    assert_not_includes select_options, [inactive_portfolio.name, inactive_portfolio.id]
  end

  # Instance method tests
  test "points_count should return correct count" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Count Test #{SecureRandom.hex(4)}"))
    assert_equal 0, portfolio.points_count

    # This would require Point model to be fully set up with associations
    # For now, we'll test that the method exists and returns a number
    assert portfolio.points_count.is_a?(Integer)
  end

  test "active_status should return correct status" do
    active_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Active Status #{SecureRandom.hex(4)}"))
    assert_equal "Active", active_portfolio.active_status

    inactive_portfolio = Portfolio.create!(@valid_attributes.merge(name: "Inactive Status #{SecureRandom.hex(4)}", active: false))
    assert_equal "Inactive", inactive_portfolio.active_status
  end

  test "display_name should return name" do
    test_name = "Display Test #{SecureRandom.hex(4)}"
    portfolio = Portfolio.create!(@valid_attributes.merge(name: test_name))
    assert_equal portfolio.name, portfolio.display_name
  end

  test "can_be_deleted should return true when no points exist" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Delete Test #{SecureRandom.hex(4)}"))
    assert portfolio.can_be_deleted?
  end

  test "toggle_active! should switch active status" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Toggle Test #{SecureRandom.hex(4)}", active: true))

    portfolio.toggle_active!
    assert_not portfolio.active?

    portfolio.toggle_active!
    assert portfolio.active?
  end

  # Association tests
  test "should have points association" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Association Test #{SecureRandom.hex(4)}"))
    assert_respond_to portfolio, :points
  end

  test "should restrict deletion when points exist" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Restrict Test #{SecureRandom.hex(4)}"))

    # Create a user first
    user = User.create!(
      email: "test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    # Create a theme
    theme = Theme.create!(
      name: "Test Theme #{SecureRandom.hex(4)}",
      description: "Test theme",
      color: "#FF0000",
      active: true,
      portfolio: portfolio
    )

    # Create a point associated with the portfolio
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
      portfolio.destroy
    end

    # Should be able to delete after removing points and themes
    point.destroy
    theme.destroy
    assert portfolio.destroy
  end

  # Edge cases
  test "should handle nil color gracefully" do
    portfolio = Portfolio.create!(@valid_attributes.merge(name: "Nil Color #{SecureRandom.hex(4)}", color: nil))
    assert_nil portfolio.color
    assert portfolio.valid?
  end

  test "should handle empty strings" do
    portfolio = Portfolio.new(@valid_attributes.merge(name: "", description: ""))
    assert_not portfolio.valid?
    assert_includes portfolio.errors[:name], "não pode estar em branco"
  end

  test "should handle very long valid names" do
    long_name = "A" * 100  # Exactly at the limit
    portfolio = Portfolio.new(@valid_attributes.merge(name: long_name))
    assert portfolio.valid?
  end

  test "should handle special characters in name" do
    special_names = ["Must-Visit Places", "Family & Friends", "Weekend/Holiday", "Portfolio #1"]

    special_names.each_with_index do |name, index|
      portfolio = Portfolio.create!(@valid_attributes.merge(name: "#{name} #{index} #{SecureRandom.hex(4)}"))
      assert portfolio.valid?, "Name '#{name}' should be valid"
    end
  end

  test "name normalization should handle various cases" do
    test_cases = [
      {input: "must visit", expected: "must visit"},
      {input: "MUST VISIT", expected: "MUST VISIT"},
      {input: "hidden-gems", expected: "hidden-gems"},
      {input: "family_friendly", expected: "family_friendly"},
      {input: "  spaced  portfolio  ", expected: "spaced  portfolio"}
    ]

    test_cases.each do |test_case|
      portfolio = Portfolio.new(@valid_attributes.merge(name: test_case[:input]))
      portfolio.valid?
      assert_equal test_case[:expected], portfolio.name, "Failed for input: '#{test_case[:input]}'"
    end
  end

  test "color normalization should handle various formats" do
    test_cases = [
      {input: "00ff00", expected: "#00FF00"},
      {input: "#00ff00", expected: "#00FF00"},
      {input: "DEF789", expected: "#DEF789"},
      {input: "#def789", expected: "#DEF789"}
    ]

    test_cases.each do |test_case|
      portfolio = Portfolio.new(@valid_attributes.merge(color: test_case[:input]))
      portfolio.valid?
      assert_equal test_case[:expected], portfolio.color, "Failed for input: '#{test_case[:input]}'"
    end
  end

  teardown do
    # Delete points first to avoid foreign key constraint issues
    Point.destroy_all if defined?(Point)
    # Delete portfolios that don't have any restriction issues
    Portfolio.all.find_each do |portfolio|
      portfolio.destroy
    rescue ActiveRecord::DeleteRestrictionError
      # Skip portfolios that have points (from seed data)
    end
    User.destroy_all if defined?(User)
    if defined?(Theme)
      Theme.all.find_each do |theme|
        theme.destroy
      rescue ActiveRecord::DeleteRestrictionError
        # Skip themes that have points (from seed data)
      end
    end
  end
end
