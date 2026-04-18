require "application_system_test_case"

class PointsInterventionTypeTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(
      email: "system_test@example.com",
      password: "password123",
      password_confirmation: "password123"
    )

    @portfolio = Portfolio.create!(
      name: "System Test Portfolio",
      description: "Portfolio for system test",
      color: "#10B981",
      active: true
    )

    @theme = Theme.create!(
      name: "System Test Theme",
      description: "Theme for system test",
      color: "#3B82F6",
      active: true,
      portfolio: @portfolio
    )

    @point = Point.create!(
      title: "System Test Point",
      description: "Point for intervention type system test.",
      latitude: 38.7223,
      longitude: -9.1393,
      user: @user,
      theme: @theme,
      portfolio: @portfolio
    )
  end

  test "editing intervention type updates the point" do
    login_as(@user, scope: :user)

    visit edit_dashboard_point_path(@point)

    select "Planeamento", from: "Tipo de intervenção"
    click_on "Atualizar Ponto"

    assert_text "Planeamento"
  end
end
