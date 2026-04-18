class Avo::Filters::PortfolioFilter < Avo::Filters::MultipleSelectFilter
  self.name = "Portfolio"

  def apply(request, query, value)
    return query if value.blank?

    query.where(portfolio_id: value)
  end

  def options
    Portfolio
      .order(:name)
      .pluck(:id, :name)
      .to_h
  end
end
