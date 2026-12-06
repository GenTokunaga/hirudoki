module ApplicationHelper
  def flash_alert_class(type)
    case type.to_s
    when 'notice' then 'alert-success'
    when 'alert' then 'alert-danger'
    else 'alert-info'
    end
  end

  def active_badge(active, active_label: '有効', inactive_label: '無効')
    if active
      tag.span active_label, class: 'badge text-bg-success'
    else
      tag.span inactive_label, class: 'badge text-bg-secondary'
    end
  end

  def nav_link_to(name, path, icon:, current: false)
    current ||= nav_current?(path)
    link_to path, class: ['nav-link', 'header-nav-item', { 'active' => current }],
                  aria: { current: (current ? 'page' : nil) } do
      header_nav_icon_with_label(name, icon:)
    end
  end

  def header_nav_icon_with_label(name, icon:)
    safe_join([tag.i(class: ['bi', icon], 'aria-hidden': true), tag.span(name, class: 'header-nav-label')])
  end

  def admin_menu_link_to(name, path, icon:, current: false)
    current ||= nav_current?(path)
    link_to path, class: ['nav-link', 'admin-menu-link', { 'active' => current }],
                  aria: { current: (current ? 'page' : nil) } do
      safe_join([tag.i(class: ['bi', icon], 'aria-hidden': true), name])
    end
  end

  # NOTE: simple_formのエラーを入力欄にエラーがある時だけ出すための判定。baseエラー(締切後注文など)のみの時は出さない
  def field_errors?(record)
    (record.errors.attribute_names - [:base]).any?
  end

  def mypage_section?
    controller_path.match?(%r{\A(mypages|orders|users/registrations)(/|\z)})
  end

  def subscription_order_generation_section?
    controller_path == 'admins/subscription_order_generations'
  end

  private

  def nav_current?(path)
    current_page?(path) || within_section?(path)
  end

  def within_section?(path)
    path != root_path && (request.path == path || request.path.start_with?("#{path}/"))
  end
end
