class Bento < ApplicationRecord
  BENTO_TYPES = %w[japanese western chinese healthy].index_with(&:itself).freeze
  IMAGE_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  IMAGE_FORMAT_NAMES = %w[JPEG PNG WebP].freeze
  IMAGE_MAX_SIZE_MB = 5
  IMAGE_MAX_SIZE = IMAGE_MAX_SIZE_MB.megabytes

  enum :bento_type, BENTO_TYPES, validate: true

  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [176, 176], preprocessed: true
    attachable.variant :full, resize_to_limit: [480, nil], preprocessed: true
  end

  has_many :daily_menus, dependent: :restrict_with_error
  has_many :orders, through: :daily_menus
  has_many :reviews, through: :orders

  validates :name, presence: true, length: { maximum: 50 }
  validates :description, length: { maximum: 1000 }
  validates :price, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100_000 }
  validates :on_sale, inclusion: { in: [true, false] }
  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 9_999 }
  validate :image_must_be_acceptable

  scope :sorted, -> { order(:position, :id) }
  scope :on_sale, -> { where(on_sale: true) }

  def self.next_position
    maximum(:position).to_i + 1
  end

  def self.image_format_label
    IMAGE_FORMAT_NAMES.join('・')
  end

  def self.image_max_size_label
    "#{IMAGE_MAX_SIZE_MB}MB"
  end

  def average_rating
    reviews.average(:rating)&.round(1)
  end

  private

  def image_must_be_acceptable
    return unless image.attached?

    errors.add(:image, :invalid_content_type, formats: self.class.image_format_label) unless image.blob.content_type.in?(IMAGE_CONTENT_TYPES)
    errors.add(:image, :too_large, size: self.class.image_max_size_label) if image.blob.byte_size > IMAGE_MAX_SIZE
  end
end
