module OrdersHelper
  def quantity_options
    Order::QUANTITY_RANGE.map { ["#{it}個", it] }
  end

  def delivery_area_options
    DeliveryArea.active.sorted.map { ["#{it.name}（#{formatted_postal_code(it.postal_code)}）", it.id] }
  end

  def order_status_options
    Order.statuses.keys.map { [Order.human_enum_name(:status, it), it] }
  end

  def subscription_order_badge(order)
    tag.span '定期', class: 'badge text-bg-light border' if order.subscription_id?
  end

  def order_status_badge(order)
    label = Order.human_enum_name(:status, order.status)
    if order.ordered?
      tag.span label, class: 'badge text-bg-primary'
    elsif order.received?
      tag.span label, class: 'badge text-bg-success'
    else
      tag.span label, class: 'badge text-bg-secondary'
    end
  end

  def daily_menu_order_button(daily_menu, now: Time.current)
    if !daily_menu.orderable_at?(now)
      disabled_order_button('受付終了')
    elsif daily_menu.remaining_stock.zero?
      disabled_order_button('売り切れ')
    else
      link_to '注文する', new_daily_menu_order_path(daily_menu), class: 'btn btn-sm btn-primary'
    end
  end

  def order_unchangeable_reason(order, now: Time.current)
    if !order.ordered?
      t('activerecord.errors.models.order.unchangeable_status', status: Order.human_enum_name(:status, order.status))
    elsif !order.daily_menu.before_deadline?(now)
      t('activerecord.errors.models.order.change_deadline_passed', deadline: DailyMenu::ORDER_DEADLINE_TIME)
    end
  end

  def daily_quantity_limit_hint
    t('orders.hints.daily_quantity_limit', limit: Order::DAILY_QUANTITY_LIMIT)
  end

  def change_deadline_note
    t('orders.notes.change_deadline', deadline: DailyMenu::ORDER_DEADLINE_TIME)
  end

  private

  def disabled_order_button(reason)
    tag.button reason, type: 'button', class: 'btn btn-sm btn-secondary', disabled: true
  end
end
