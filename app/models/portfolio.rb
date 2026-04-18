class Portfolio < ApplicationRecord
  # Associations
  has_many :points, dependent: :restrict_with_exception
  has_many :themes, dependent: :restrict_with_exception

  # Validations
  validates :name, presence: true, length: {maximum: 100}, uniqueness: {case_sensitive: false}
  validates :description, length: {maximum: 500}
  validates :color, format: {with: /\A#[0-9A-Fa-f]{6}\z/, message: "must be a valid hex color code"}, allow_blank: true
  validates :active, inclusion: {in: [true, false]}

  # Scopes
  scope :active, -> { where(active: true) }
  scope :inactive, -> { where(active: false) }
  scope :ordered, -> { order(:name) }

  # Callbacks
  before_validation :normalize_name
  before_validation :normalize_color

  # Class methods
  def self.for_select
    active.ordered.pluck(:name, :id)
  end

  # Instance methods
  def points_count
    points.count
  end

  def themes_count
    themes.count
  end

  def active_status
    active? ? "Active" : "Inactive"
  end

  def display_name
    name
  end

  def can_be_deleted?
    points_count.zero? && themes_count.zero?
  end

  def toggle_active!
    update!(active: !active)
  end

  private

  def normalize_name
    self.name = name.strip if name.present?
  end

  def normalize_color
    if color.present?
      # Ensure color starts with # and is uppercase
      self.color = "##{color.gsub(/^#/, "").upcase}"
    end
  end
end
