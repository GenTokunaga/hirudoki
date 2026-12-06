class DailyMenu < ApplicationRecord
  MONTH_FORMAT = /\A(\d{4})-(0[1-9]|1[0-2])\z/
  ORDER_DEADLINE_TIME = '10:00'.freeze
  ORDERABLE_DAYS_AHEAD = 14

  belongs_to :bento
  has_many :orders, dependent: :restrict_with_error

  validates :served_on, presence: true
  validates :stock_limit, presence: true, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than_or_equal_to: 1_000 }
  validate :bento_type_must_be_unique_on_served_on

  with_options on: :update do
    validate :served_on_and_bento_must_not_change_after_ordered
  end

  scope :served_in, ->(dates) { where(served_on: dates) }
  scope :ordered, -> { joins(:bento).order(:served_on, 'bentos.position', :id) }
  scope :on_sale, -> { joins(:bento).where(bentos: { on_sale: true }) }

  def self.parse_month(text, fallback:)
    year, month = text.to_s.match(MONTH_FORMAT)&.captures
    return fallback.beginning_of_month if year.nil?

    Date.new(year.to_i, month.to_i)
  end

  def self.order_deadline_on(served_on)
    Time.zone.parse("#{served_on} #{ORDER_DEADLINE_TIME}")
  end

  def self.within_orderable_days?(served_on, today)
    served_on <= today + ORDERABLE_DAYS_AHEAD
  end

  def ordered_quantity
    orders.reject(&:canceled?).sum(&:quantity)
  end

  def remaining_stock
    [stock_limit - ordered_quantity, 0].max
  end

  # NOTE: 仕様の「10:00を過ぎたら利用者は変更できない」に合わせ、10:00ちょうどを締切後としている（docs/decisions.md参照）
  def before_deadline?(time)
    time < order_deadline
  end

  def within_orderable_days?(date)
    self.class.within_orderable_days?(served_on, date)
  end

  def orderable_at?(time)
    bento.on_sale? && before_deadline?(time) && within_orderable_days?(time.to_date)
  end

  def order_deadline
    self.class.order_deadline_on(served_on)
  end

  private

  # NOTE: 弁当タイプは弁当テーブルにしかないためDBの一意制約にできず、アプリ側で確認している（docs/decisions.md参照）。
  #       同時に登録されると重複しうるが、献立を登録するのは管理者だけなので許容
  def bento_type_must_be_unique_on_served_on
    return if served_on.blank? || bento.blank?

    duplicated = DailyMenu.joins(:bento)
                          .where(served_on:, bentos: { bento_type: bento.bento_type })
                          .where.not(id:)
                          .exists?
    return unless duplicated

    errors.add(:bento_id, :bento_type_taken,
               served_on: I18n.l(served_on), bento_type: Bento.human_enum_name(:bento_type, bento.bento_type))
  end

  def served_on_and_bento_must_not_change_after_ordered
    return unless (will_save_change_to_served_on? || will_save_change_to_bento_id?) && orders.exists?

    errors.add(:served_on, :ordered_menu_unchangeable) if will_save_change_to_served_on?
    errors.add(:bento_id, :ordered_menu_unchangeable) if will_save_change_to_bento_id?
  end
end
