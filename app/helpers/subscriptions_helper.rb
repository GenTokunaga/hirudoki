module SubscriptionsHelper
  def wday_name(wday)
    I18n.t('date.day_names')[wday]
  end

  def wday_options
    Subscription::WDAYS.map { [wday_name(it), it] }
  end

  def subscription_delivery_area_options(subscription)
    saved_area = subscription.saved_delivery_area
    return delivery_area_options if saved_area.nil? || saved_area.active?

    [["#{saved_area.name}（#{formatted_postal_code(saved_area.postal_code)}）※無効", saved_area.id], *delivery_area_options]
  end

  def weekdays_only_note
    t('subscriptions.notes.weekdays_only',
      first: I18n.t('date.abbr_day_names')[Subscription::WDAYS.first], last: I18n.t('date.abbr_day_names')[Subscription::WDAYS.last])
  end
end
