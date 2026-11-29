class Admins::SubscriptionOrderGenerationsController < Admins::ApplicationController
  def show
    @generation = SubscriptionOrderGeneration.new(served_on: params[:served_on])
    @generation.served_on ||= Date.current
    @subscription_orders = @generation.subscription_orders
    @skipped_subscriptions = @generation.skipped_subscriptions
    @pending_subscriptions = @generation.pending_subscriptions
  end

  def new
    @generation = SubscriptionOrderGeneration.new(served_on: Date.current)
  end

  def create
    @generation = SubscriptionOrderGeneration.new(params.expect(subscription_order_generation: [:served_on]))
    if @generation.submit(now: Time.current)
      redirect_to admins_subscription_order_generation_path(served_on: @generation.served_on),
                  notice: "#{I18n.l(@generation.served_on, format: :with_wday)} 提供分の定期注文を生成しました" \
                          "（生成 #{@generation.generated_orders.size} 件 / スキップ #{@generation.skips.size} 件）。"
    else
      render :new, status: :unprocessable_content
    end
  end
end
