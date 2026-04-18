class AddPortfolioToThemes < ActiveRecord::Migration[8.1]
  def change
    add_reference :themes, :portfolio, null: true, foreign_key: true, index: true

    # If you have existing themes, you'll need to assign them to portfolios
    # Uncomment and modify the following lines as needed:
    #
    # # Get the first portfolio or create a default one
    # default_portfolio = Portfolio.first || Portfolio.create!(
    #   name: "Default Portfolio",
    #   description: "Default portfolio for existing themes",
    #   active: true
    # )
    #
    # # Assign all existing themes to the default portfolio
    # Theme.where(portfolio_id: nil).update_all(portfolio_id: default_portfolio.id)
    #
    # # Now make the column non-null
    # change_column_null :themes, :portfolio_id, false
  end
end
