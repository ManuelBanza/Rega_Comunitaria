class AssignThemesToDefaultPortfolio < ActiveRecord::Migration[8.1]
  def up
    # Get the first portfolio to assign themes to
    default_portfolio = Portfolio.first

    if default_portfolio.nil?
      # Create a default portfolio if none exists
      default_portfolio = Portfolio.create!(
        name: "Default Portfolio",
        description: "Default portfolio for existing themes",
        active: true
      )
    end

    # Assign all themes without a portfolio to the default portfolio
    Theme.where(portfolio_id: nil).update_all(portfolio_id: default_portfolio.id)

    # Make the column non-null now that all themes have portfolios
    change_column_null :themes, :portfolio_id, false
  end

  def down
    # Make the column nullable again
    change_column_null :themes, :portfolio_id, true
  end
end
