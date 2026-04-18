class Point < ApplicationRecord
  include OpaqueId::Model

  # Configure OpaqueId to use slug column with shorter length
  self.opaque_id_column = :slug
  self.opaque_id_length = 8

  serialize :geometry_coordinates, coder: JSON

  enum :geometry_type, {point: "point", polygon: "polygon", line: "line"}, validate: true

  # Use slug for URL generation
  def to_param
    slug
  end

  # Associations
  belongs_to :user
  belongs_to :theme
  belongs_to :portfolio

  # Photo attachments for multiple images
  has_many_attached :photos

  # Validations
  validates :title, presence: true, length: {maximum: 255}
  validates :description, presence: true, length: {maximum: 2000}
  validates :latitude, presence: true, numericality: {greater_than_or_equal_to: -90, less_than_or_equal_to: 90}
  validates :longitude, presence: true, numericality: {greater_than_or_equal_to: -180, less_than_or_equal_to: 180}
  validates :address, length: {maximum: 500}, allow_blank: true

  INTERVENTION_TYPES = %w[operational planning].freeze
  validates :intervention_type, inclusion: {in: INTERVENTION_TYPES}

  # Custom validation for photo file types and size
  validate :acceptable_photos
  validate :theme_is_active
  validate :portfolio_is_active
  validate :theme_belongs_to_portfolio
  validate :geometry_coordinates_valid, if: -> { polygon? || line? }

  # Scopes for common queries
  scope :by_theme, ->(theme_id) { where(theme_id: theme_id) }
  scope :by_portfolio, ->(portfolio_id) { where(portfolio_id: portfolio_id) }
  scope :by_user, ->(user) { where(user: user) }
  scope :recent, -> { order(created_at: :desc) }
  scope :with_photos, -> { joins(:photos_attachments) }
  scope :with_active_theme, -> { joins(:theme).where(themes: {active: true}) }
  scope :with_active_portfolio, -> { joins(:portfolio).where(portfolios: {active: true}) }
  scope :resolved, -> { where.not(resolved_at: nil) }
  scope :unresolved, -> { where(resolved_at: nil) }

  # Delegations for easier access to theme and portfolio properties
  delegate :name, to: :theme, prefix: true, allow_nil: true
  delegate :color, to: :theme, prefix: true, allow_nil: true
  delegate :name, to: :portfolio, prefix: true, allow_nil: true
  delegate :color, to: :portfolio, prefix: true, allow_nil: true

  # Instance methods
  def main_photo
    (photos.attached? && photos.any?) ? photos_sorted.first : nil
  end

  def photos_sorted
    return photos unless photos.attached? && photos.any?

    photos.sort_by do |photo|
      context = get_photo_context(photo)
      position = get_photo_position(photo)
      context_order = case context
      when "after" then 0
      when "before" then 1
      else 2
      end
      [context_order, position]
    end
  end

  def get_photo_position(photo)
    return 999 unless photo.blob&.metadata
    photo.blob.metadata.with_indifferent_access[:position] || 999
  end

  def update_photo_position(photo_id, new_position)
    photo = photos.find { |p| p.id.to_s == photo_id.to_s }
    return false unless photo&.blob

    current_metadata = photo.blob.metadata || {}
    photo.blob.update!(
      metadata: current_metadata.merge(position: new_position.to_i)
    )
    true
  rescue => e
    Rails.logger.error "Error updating photo #{photo_id} position: #{e.message}"
    false
  end

  def photo_count
    photos.attached? ? photos.count : 0
  end

  def main_photo_attached?
    photos.attached? && photos.any?
  end

  def attach_photos_with_metadata(files, photo_context: nil)
    return if files.blank?

    Array(files).each do |file|
      # Skip empty strings or other blank values that can come from form submissions
      next if file.blank?

      metadata = build_photo_metadata(photo_context)
      photos.attach(io: file, filename: file.original_filename, metadata: metadata)
    end
  end

  def update_photo_context(photo_id, new_context)
    photo = photos.find { |p| p.id.to_s == photo_id.to_s }
    return false unless photo&.blob

    current_metadata = photo.blob.metadata || {}
    photo.blob.update!(
      metadata: current_metadata.merge(
        photo_context: new_context,
        context_updated_at: Time.current.iso8601
      )
    )
    true
  rescue => e
    Rails.logger.error "Error updating photo #{photo_id} context: #{e.message}"
    false
  end

  def remove_photos(photo_ids)
    return if photo_ids.blank?
    photos.where(id: photo_ids).find_each(&:purge)
  end

  def get_photo_context(photo)
    return nil unless photo.blob.metadata

    photo_metadata = photo.blob.metadata.with_indifferent_access
    context = photo_metadata[:photo_context]

    case context
    when "before"
      "before"
    when "after"
      "after"
    else
      # Fallback to timestamp comparison
      if resolved_at.nil?
        "before"
      else
        (photo.blob.created_at < resolved_at) ? "before" : "after"
      end
    end
  end

  def theme_display
    theme&.display_name || "Unknown Theme"
  end

  def portfolio_display
    portfolio&.display_name || "Unknown Portfolio"
  end

  def has_photos?
    photos.attached? && photos.any? && photos.any?(&:persisted?)
  end

  def summary
    description.truncate(100)
  end

  def location_info
    {
      title: title,
      description: summary,
      theme: theme_display,
      portfolio: portfolio_display,
      theme_color: theme_color,
      portfolio_color: portfolio_color,
      photo_count: photo_count,
      latitude: latitude,
      longitude: longitude,
      address: address
    }
  end

  def coordinates
    [latitude, longitude] if has_coordinates?
  end

  def has_coordinates?
    latitude.present? && longitude.present?
  end


  def coordinates_display
    return "Localização não disponível" unless has_coordinates?
    "#{latitude.round(6)}, #{longitude.round(6)}"
  end

  def google_maps_url
    return nil unless has_coordinates?
    "https://www.google.com/maps?q=#{latitude},#{longitude}"
  end

  def resolved?
    resolved_at.present?
  end

  def resolve!
    update!(resolved_at: Time.current)
  end

  def unresolve!
    update!(resolved_at: nil)
  end

  def resolved_status
    resolved? ? "Resolvido" : "Por resolver"
  end

  def toggle_resolved!
    if resolved?
      unresolve!
    else
      resolve!
    end
  end

  # Virtual attribute for form checkbox
  def resolved
    resolved?
  end

  def resolved=(value)
    if ActiveRecord::Type::Boolean.new.cast(value)
      self.resolved_at = Time.current if resolved_at.nil?
    else
      self.resolved_at = nil
    end
  end

  private

  before_validation :parse_polygon_string

  def parse_polygon_string
    return unless geometry_coordinates.is_a?(String) && geometry_coordinates.present?
    self.geometry_coordinates = JSON.parse(geometry_coordinates)
  rescue JSON::ParserError
    errors.add(:geometry_coordinates, "não é JSON válido")
  end

  def geometry_coordinates_valid
    coords = geometry_coordinates
    if polygon?
      ring = coords.is_a?(Array) && coords.length == 1 && coords[0]
      unless ring.is_a?(Array) && ring.length >= 4 && ring.first == ring.last
        errors.add(:geometry_coordinates, "deve ser um anel fechado com pelo menos 4 coordenadas")
      end
    elsif line?
      unless coords.is_a?(Array) && coords.length >= 2 && coords.all? { |c| c.is_a?(Array) && c.length == 2 }
        errors.add(:geometry_coordinates, "deve ter pelo menos 2 coordenadas [longitude, latitude]")
      end
    end
  rescue
    errors.add(:geometry_coordinates, "contém dados de coordenadas inválidos")
  end

  def acceptable_photos
    return unless photos.attached?
    return unless photos.respond_to?(:count) && photos.respond_to?(:each)

    # Limit number of photos
    if photos.count > 10
      errors.add(:photos, "cannot exceed 10 images")
    end

    photos.each do |photo|
      next unless photo.blob

      # Check file size (max 10MB per photo)
      if photo.blob.byte_size > 10.megabytes
        errors.add(:photos, "must be less than 10MB each")
      end

      # Check file type
      unless photo.blob.content_type.in?(["image/jpeg", "image/jpg", "image/png", "image/gif", "image/webp"])
        errors.add(:photos, "must be JPEG, PNG, GIF, or WebP format")
      end
    end
  end

  def theme_is_active
    return unless theme

    unless theme.active?
      errors.add(:theme, "must be active")
    end
  end

  def portfolio_is_active
    return unless portfolio

    unless portfolio.active?
      errors.add(:portfolio, "must be active")
    end
  end

  def theme_belongs_to_portfolio
    return unless theme && portfolio

    unless theme.portfolio_id == portfolio.id
      errors.add(:theme, "must belong to the selected portfolio")
    end
  end

  def build_photo_metadata(photo_context = nil)
    metadata = {
      uploaded_at: Time.current.iso8601,
      point_resolved_status_at_upload: resolved?,
      point_resolved_at_when_uploaded: resolved_at&.iso8601
    }

    metadata[:photo_context] = case photo_context
    when "before", "after"
      photo_context
    when "auto", nil
      # Auto-determine context based on current resolution status
      resolved? ? "after" : "before"
    else
      "before" # Default fallback
    end

    metadata
  end
end
