# Points data with all required attributes for map display
json.points @points do |point|
  json.id point.slug
  json.title point.title
  json.description point.summary
  json.latitude point.latitude
  json.longitude point.longitude
  json.geometry_type point.geometry_type

  json.geometry do
    if point.polygon?
      json.type "Polygon"
      json.coordinates point.geometry_coordinates
    elsif point.line?
      json.type "LineString"
      json.coordinates point.geometry_coordinates
    else
      json.type "Point"
      json.coordinates [point.longitude, point.latitude]
    end
  end

  json.resolved point.resolved?
  json.intervention_type point.intervention_type

  json.theme do
    json.id point.theme&.id
    json.name point.theme&.name || "Unknown Theme"
    json.color point.theme&.color || "#6B7280"
  end

  json.portfolio do
    json.id point.portfolio&.id
    json.name point.portfolio&.name || "Unknown Portfolio"
    json.color point.portfolio&.color || "#6B7280"
  end

  json.photo_url do
    if point.main_photo_attached?
      begin
        url_for(point.main_photo.variant(resize_to_limit: [300, 200]))
      rescue => e
        Rails.logger.error "Error generating photo URL for point #{point.id}: #{e.message}"
        nil
      end
    end
  end

  json.photo_count point.photo_count
end

# Themes data for legend and filtering
json.themes @themes do |theme|
  json.id theme.id
  json.name theme.name
  json.color theme.color || "#6B7280"
  json.count @points.count { |p| p.theme_id == theme.id }
end

# Portfolios data for legend and filtering
json.portfolios @portfolios do |portfolio|
  json.id portfolio.id
  json.name portfolio.name
  json.color portfolio.color || "#6B7280"
  json.count @points.count { |p| p.portfolio_id == portfolio.id }
end

# Intervention types data for legend and filtering
json.intervention_types do
  json.operational @points.count { |p| p.intervention_type == "operational" }
  json.planning @points.count { |p| p.intervention_type == "planning" }
end

# Metadata for summary information
json.meta do
  json.total_count @points.count
  json.themes_count @themes.count
  json.portfolios_count @portfolios.count
end
