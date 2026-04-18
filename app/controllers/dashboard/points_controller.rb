class Dashboard::PointsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_point, only: [:show, :edit, :update, :destroy]
  before_action :set_points, only: [:download]

  def index
    @points = if current_user.admin?
      Point.includes(:user, :theme, :portfolio, photos_attachments: :blob)
        .recent
    else
      current_user.points.includes(:theme, :portfolio, photos_attachments: :blob)
        .recent
    end
  end

  def show
  end

  def new
    @point = current_user.points.build
    @themes = Theme.active.ordered
    @portfolios = Portfolio.active.ordered
  end

  def create
    @point = current_user.points.build(point_params.except(:photos))

    if @point.save
      attach_new_photos(@point)
      redirect_to dashboard_point_path(@point), notice: "Ponto criado com sucesso!"
    else
      @themes = Theme.active.ordered
      @portfolios = Portfolio.active.ordered
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @themes = Theme.active.ordered
    @portfolios = Portfolio.active.ordered
  end

  def update
    @point.remove_photos(params[:point][:photo_ids_to_remove])
    update_existing_photo_contexts
    update_photo_positions
    attach_new_photos(@point)

    if @point.update(point_params.except(:photos, :photo_ids_to_remove))
      redirect_to dashboard_point_path(@point), notice: "Ponto atualizado com sucesso!"
    else
      @themes = Theme.active.ordered
      @portfolios = Portfolio.active.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @point.destroy
    redirect_to dashboard_points_path, notice: "Ponto removido com sucesso!"
  end

  def download
    csv_content = Points::CsvExportService.export(@points)

    send_data(
      csv_content,
      filename: "points_export_#{Time.current.strftime("%Y%m%d_%H%M%S")}.csv",
      type: "text/csv",
      disposition: "inline"
    )
  end

  private

  def set_point
    @point = Point.find_by_slug!(params[:id])
  end

  def set_points
    @points = if current_user.admin?
      Point.includes(:user, :theme, :portfolio, photos_attachments: :blob)
    else
      current_user.points.includes(:theme, :portfolio, photos_attachments: :blob)
    end
  end

  def point_params
    permitted_params = [
      :title, :description, :latitude, :longitude, :address, :theme_id, :portfolio_id,
      :intervention_type, :geometry_type, :geometry_coordinates, {photos: [], photo_ids_to_remove: []}
    ]

    permitted_params << :resolved if current_user&.admin?

    result = params.require(:point).permit(permitted_params)
    result[:geometry_coordinates] = nil if result[:geometry_coordinates].blank?
    result
  end

  def attach_new_photos(point)
    photos = params.dig(:point, :photos)
    return unless photos.present? && photos.any?(&:present?)

    point.attach_photos_with_metadata(photos)
  end

  def update_existing_photo_contexts
    contexts = params.permit(existing_photo_contexts: {})[:existing_photo_contexts]
    return if contexts.blank?

    contexts.each do |photo_id, new_context|
      @point.update_photo_context(photo_id, new_context)
    end
  end

  def update_photo_positions
    positions = params.permit(photo_positions: {})[:photo_positions]
    return if positions.blank?

    positions.each do |photo_id, position|
      @point.update_photo_position(photo_id, position)
    end
  end
end
