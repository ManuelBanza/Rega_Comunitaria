class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :invitable, :database_authenticatable, :registerable,
    :recoverable, :rememberable, :validatable

  # Associations
  has_many :points, dependent: :destroy

  # Validations
  validates :admin, inclusion: {in: [true, false]}

  # Scopes
  scope :admins, -> { where(admin: true) }
  scope :non_admins, -> { where(admin: false) }

  # Instance methods
  def points_count
    points.count
  end

  def recent_points(limit = 5)
    points.recent.limit(limit)
  end
end
