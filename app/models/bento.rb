class Bento < ApplicationRecord
  BENTO_TYPES = %w[japanese western chinese healthy].index_with(&:itself).freeze
  IMAGE_CONTENT_TYPES = %w[image/jpeg image/png image/webp].freeze
  IMAGE_MAX_SIZE = 5.megabytes

  enum :bento_type, BENTO_TYPES, validate: true

  # NOTE: 高解像度ディスプレイでもぼやけないよう、表示サイズの 2 倍の大きさで作っている。
  #       表示サイズごとに variant を作ると変換と保存が増えるため、一覧用と詳細用の 2 つにまとめた。
  #       詳細は写真全体を見せたいので切り抜かずに縮小する。原寸のまま配信しないのは、最大 5MB あり表示が遅くなるため
  has_one_attached :image do |attachable|
    attachable.variant :thumb, resize_to_fill: [176, 176], preprocessed: true
    attachable.variant :full, resize_to_limit: [480, nil], preprocessed: true
  end
  # NOTE: 仕様 3-7。販売をやめるときは削除ではなく非販売にする運用のため、献立から参照されていれば削除できなくしている。
  #       注文は献立を参照し、献立は注文があると削除できないので、注文のある弁当もここで削除できなくなる
  has_many :daily_menus, dependent: :restrict_with_error
  has_many :orders, through: :daily_menus
  has_many :reviews, through: :orders

  validates :name, presence: true, length: { maximum: 50 }
  validates :description, length: { maximum: 1000 }
  validates :price, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 100_000 }
  validates :on_sale, inclusion: { in: [true, false] }
  validates :position, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 1, less_than_or_equal_to: 9_999 }
  validate :image_must_be_acceptable

  scope :ordered, -> { order(:position, :id) }
  scope :on_sale, -> { where(on_sale: true) }

  def self.next_position
    maximum(:position).to_i + 1
  end

  def average_rating
    reviews.average(:rating)&.round(1)
  end

  private

  def image_must_be_acceptable
    return unless image.attached?

    errors.add(:image, :invalid_content_type) unless image.blob.content_type.in?(IMAGE_CONTENT_TYPES)
    errors.add(:image, :too_large, size: '5MB') if image.blob.byte_size > IMAGE_MAX_SIZE
  end
end
