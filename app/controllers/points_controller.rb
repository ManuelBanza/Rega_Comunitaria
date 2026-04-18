class PointsController < ApplicationController
  def index
    # Fetch all points with their associated themes and portfolios for map display
    @points = Point.includes(:theme, :portfolio, photos_attachments: :blob)
      .with_active_theme
      .with_active_portfolio
      .where.not(latitude: nil, longitude: nil)
      .order(:title)

    # Prepare unique themes and portfolios for filtering
    @themes = @points.map(&:theme).uniq.compact
    @portfolios = @points.map(&:portfolio).uniq.compact

    # Jbuilder will handle the JSON rendering
  end

  def overview
    # Fetch individual point for sidebar overview
    @point = Point.includes(:theme, :portfolio, photos_attachments: :blob)
      .with_active_theme
      .with_active_portfolio
      .find_by_slug!(params[:id])

    respond_to do |format|
      format.html { render partial: "overview", layout: false }
    end
  rescue ActiveRecord::RecordNotFound
    respond_to do |format|
      format.html { head :not_found }
    end
  end
end
