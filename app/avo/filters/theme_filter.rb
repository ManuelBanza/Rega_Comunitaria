class Avo::Filters::ThemeFilter < Avo::Filters::MultipleSelectFilter
  self.name = "Theme"

  def apply(request, query, value)
    return query if value.blank?

    query.where(theme_id: value)
  end

  def options
    Theme
      .order(:name)
      .pluck(:id, :name)
      .to_h
  end
end
