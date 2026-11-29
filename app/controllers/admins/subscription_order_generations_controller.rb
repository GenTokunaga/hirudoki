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
      redirect_to admins_subscription_order_generation_path(served_on: @generation.served_on), notice: generation_notice
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  # NOTE: 画面の一覧はその日の累計なので、通知では今回新しく作った件数だと分かるようにしている
  def generation_notice
    served_on = I18n.l(@generation.served_on, format: :with_wday)
    already_generated = @generation.skips.count { it.reason == :already_generated }
    note = already_generated.positive? ? "（すでに生成済みの #{already_generated} 件は作り直していません）" : ''
    "#{served_on} 提供分の定期注文を生成しました。今回新しく作った注文は #{@generation.generated_orders.size} 件です#{note}。"
  end
end
