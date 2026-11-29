class Order < ApplicationRecord
  QUANTITY_RANGE = (1..3)
  DAILY_QUANTITY_LIMIT = 3

  enum :status, {
    ordered: 'ordered',
    received: 'received',
    canceled: 'canceled',
  }, default: :ordered, validate: true

  belongs_to :user
  belongs_to :daily_menu
  belongs_to :delivery_area
  belongs_to :subscription, optional: true
  has_one :review, dependent: :restrict_with_error

  validates :quantity, numericality: { only_integer: true, in: QUANTITY_RANGE }
  validates :delivery_address, presence: true, length: { maximum: 255 }
  validates :unit_price, :discount_per_unit, :total_price,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  # NOTE: 締切や残数は利用者が画面から注文するときだけの条件で、管理者のステータス変更や定期注文の生成には掛けない。
  #       そのため通常の検証には入れず、独自の検証コンテキストで確認している
  with_options on: :submission do
    validate :daily_menu_must_be_orderable
    validate :delivery_area_must_be_active
  end
  validate :must_be_changeable, on: %i[quantity_change cancellation]
  with_options on: %i[submission quantity_change] do
    validate :quantity_must_be_within_remaining_stock
    validate :quantity_must_be_within_daily_limit
  end
  # NOTE: 管理者のステータス変更は自由にできるが、キャンセル済から戻すと、空いた枠に入った他の注文と合わせて
  #       残数や 1 日の上限を超えることがあるため、戻すときだけ確認している
  validate :restored_quantity_must_be_within_limits, on: :status_change, if: :restored_from_cancellation?

  scope :not_canceled, -> { where.not(status: :canceled) }
  scope :recent, -> { order(created_at: :desc, id: :desc) }

  def price
    OrderPrice.new(unit_price:, discount_per_unit:, quantity:)
  end

  def assign_total_price
    self.total_price = price.total
  end

  def submit(now:)
    @operated_at = now
    self.unit_price = daily_menu.bento.price
    self.discount_per_unit = 0
    assign_total_price if quantity.present?
    save(context: :submission)
  end

  def reviewable?
    received? && review.nil?
  end

  def changeable_at?(time)
    ordered? && daily_menu.before_deadline?(time)
  end

  def change_quantity(new_quantity, now:)
    @operated_at = now
    self.quantity = new_quantity
    assign_total_price if quantity.present?
    save(context: :quantity_change)
  end

  def change_status(new_status)
    self.status = new_status
    save(context: :status_change)
  end

  def cancel(now:)
    @operated_at = now
    self.status = :canceled
    save(context: :cancellation)
  end

  private

  def daily_menu_must_be_orderable
    if !daily_menu.bento.on_sale?
      errors.add(:base, :bento_not_on_sale)
    elsif !daily_menu.before_deadline?(@operated_at)
      errors.add(:base, :deadline_passed, deadline: Rails.configuration.x.hirudoki.order_deadline_time)
    elsif !daily_menu.within_orderable_days?(@operated_at.to_date)
      errors.add(:base, :too_far_ahead, days: Rails.configuration.x.hirudoki.orderable_days_ahead)
    end
  end

  # NOTE: キャンセルでは保存前にステータスを書き換えるため、変更前のステータスで判定している
  def must_be_changeable
    if status_in_database != 'ordered'
      errors.add(:base, :unchangeable_status, status: Order.human_enum_name(:status, status_in_database))
    elsif !daily_menu.before_deadline?(@operated_at)
      errors.add(:base, :change_deadline_passed, deadline: Rails.configuration.x.hirudoki.order_deadline_time)
    end
  end

  def delivery_area_must_be_active
    return if delivery_area.nil? || delivery_area.active?

    errors.add(:delivery_area, :inactive)
  end

  # NOTE: 定期注文の生成は残数を見ないため（仕様 3-3）、残数を超えた献立の注文もある。仕様 1-3 で生成した注文も
  #       個数を変更できるため、減らす変更まで止めないよう、新しく注文するときと個数を増やすときだけ確認している
  def quantity_must_be_within_remaining_stock
    return if quantity.blank? || (persisted? && quantity <= quantity_in_database) || !quantity_limit.exceeds_remaining_stock?

    errors.add(:quantity, :exceeds_remaining_stock, remaining_stock: quantity_limit.remaining_stock)
  end

  def quantity_must_be_within_daily_limit
    return if quantity.blank? || !quantity_limit.exceeds_daily_limit?

    errors.add(:quantity, :exceeds_daily_limit, limit: DAILY_QUANTITY_LIMIT, ordered_quantity: quantity_limit.ordered_quantity_on_served_on)
  end

  def restored_from_cancellation?
    status_in_database == 'canceled' && !canceled?
  end

  def restored_quantity_must_be_within_limits
    if quantity_limit.exceeds_remaining_stock?
      errors.add(:base, :restoration_exceeds_remaining_stock, quantity:, remaining_stock: quantity_limit.remaining_stock)
    end
    return unless quantity_limit.exceeds_daily_limit?

    errors.add(:base, :restoration_exceeds_daily_limit,
               quantity:, limit: DAILY_QUANTITY_LIMIT, ordered_quantity: quantity_limit.ordered_quantity_on_served_on)
  end

  def quantity_limit
    OrderQuantityLimit.new(self)
  end
end
