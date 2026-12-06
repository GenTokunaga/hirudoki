# NOTE: 本番のパスワードをコードやGitの履歴に残さないため、テストアカウントは環境変数で渡す。
#       開発環境では未設定なら仮の値を使い、本番では仮の値で公開しないよう未設定ならエラーにしている。
def seed_value(key, development_default)
  ENV.fetch(key) do
    raise "環境変数#{key}を設定してください" if Rails.env.production?

    development_default
  end
end

Admin.find_or_create_by!(email: seed_value('SEED_ADMIN_EMAIL', 'admin@example.com')) do |a|
  a.name = '管理者'
  a.password = seed_value('SEED_ADMIN_PASSWORD', 'password')
end

user = User.find_or_create_by!(email: seed_value('SEED_USER_EMAIL', 'user@example.com')) do |u|
  u.name = 'ひるどき 太郎'
  u.phone_number = '090-1234-5678'
  u.password = seed_value('SEED_USER_PASSWORD', 'password')
end

bento_attributes = [
  { name: '鮭の塩焼き弁当', bento_type: :japanese, price: 650, description: '脂ののった鮭を塩焼きにし、ひじきの煮物と卵焼きを添えました。' },
  { name: '肉じゃが弁当', bento_type: :japanese, price: 620, description: '甘辛く煮た肉じゃがに、ほうれん草のおひたしを合わせました。' },
  { name: 'ハンバーグ弁当', bento_type: :western, price: 700, description: 'デミグラスソースのハンバーグに、ポテトサラダを添えました。' },
  { name: 'チキン南蛮弁当', bento_type: :western, price: 680, description: '甘酢にくぐらせたチキンに、自家製のタルタルソースをかけました。' },
  { name: '麻婆豆腐弁当', bento_type: :chinese, price: 640, description: '山椒の効いた麻婆豆腐に、春雨サラダを合わせました。' },
  { name: '酢豚弁当', bento_type: :chinese, price: 660, description: '野菜たっぷりの酢豚に、中華風の卵スープの具を添えました。' },
  { name: '彩り野菜弁当', bento_type: :healthy, price: 720, description: '10種類の野菜と雑穀米で、500kcal以下に抑えました。' },
  { name: '鶏むね肉のグリル弁当', bento_type: :healthy, price: 740, description: '鶏むね肉のハーブグリルと、玄米・温野菜の組み合わせです。' },
]

bentos = bento_attributes.each_with_index.map do |attributes, index|
  bento = Bento.find_or_create_by!(name: attributes[:name]) do |b|
    b.assign_attributes(attributes.merge(position: index + 1))
  end
  unless bento.image.attached?
    image_path = Rails.root.join("db/seeds/images/#{bento.bento_type}.png")
    bento.image.attach(io: File.open(image_path), filename: "#{bento.bento_type}.png", content_type: 'image/png')
  end
  bento
end

Bento.find_or_create_by!(name: '松茸ご飯弁当（季節限定）') do |b|
  b.assign_attributes(bento_type: :japanese, price: 1_200, position: bento_attributes.size + 1, on_sale: false,
                      description: '秋の季節限定の弁当です。販売期間が終わったため非販売にしています。')
end

[
  { name: '渋谷区神南', postal_code: '1500041' },
  { name: '渋谷区宇田川町', postal_code: '1500042' },
  { name: '渋谷区道玄坂', postal_code: '1500043' },
  { name: '渋谷区桜丘町', postal_code: '1500031' },
  { name: '渋谷区代々木', postal_code: '1510053', active: false },
].each do |attributes|
  DeliveryArea.find_or_create_by!(postal_code: attributes[:postal_code]) { it.assign_attributes(attributes) }
end

bentos_by_type = bentos.group_by(&:bento_type)
(Date.current.beginning_of_month..Date.current.next_month.end_of_month).each do |served_on|
  bentos_by_type.each do |bento_type, bentos_of_type|
    # NOTE: 献立は「同じ提供日に同じ弁当タイプは1件まで」。手で登録した献立や、管理画面で弁当を変えた献立があっても
    #       止まらずに何度でも流せるよう、（提供日, 弁当）ではなく（提供日, 弁当タイプ）で有無を確かめている
    next if DailyMenu.joins(:bento).exists?(served_on:, bentos: { bento_type: })

    DailyMenu.create!(served_on:, bento: bentos_of_type[served_on.day % bentos_of_type.size], stock_limit: 20)
  end
end

reviewed_bento = Bento.find_by!(name: '鮭の塩焼き弁当')
delivery_area = DeliveryArea.find_by!(postal_code: '1500041')
[
  { rating: 5, comment: "鮭の焼き加減がちょうどよく、ご飯が進みました。\nまた注文します。", posted_at: '12:45' },
  { rating: 4, comment: '副菜の卵焼きが甘めで好みでした。', posted_at: '18:20' },
  { rating: 4, comment: '', posted_at: '13:10' },
].zip(DailyMenu.where(bento: reviewed_bento, served_on: ...Date.current).order(:served_on)).each do |review_attributes, daily_menu|
  # NOTE: 月の初めは提供済みの献立が3日分ないため、ある分だけ評価を作る
  break if daily_menu.nil?

  # NOTE: 評価一覧の並び順（新しい順）を画面で確かめられるよう、受け取った日の昼〜夜に投稿した日時にしている
  posted_at = Time.zone.parse("#{daily_menu.served_on} #{review_attributes[:posted_at]}")

  order = Order.find_or_create_by!(user:, daily_menu:) do |o|
    o.assign_attributes(delivery_area:, delivery_address: '東京都渋谷区神南1-1-1', quantity: 1, status: :received,
                        unit_price: reviewed_bento.price, discount_per_unit: 0)
    o.assign_total_price
  end
  Review.find_or_create_by!(order:) do |review|
    review.assign_attributes(review_attributes.slice(:rating, :comment).merge(created_at: posted_at, updated_at: posted_at))
  end
end

# NOTE: 製造・配達リストや請求額を画面で確かめられるよう、ログインに使わない利用者も作る。
#       ログインさせない利用者なので、パスワードは推測できない値にしている
other_user = User.find_or_create_by!(email: 'hanako@example.com') do |u|
  u.name = 'ひるどき 花子'
  u.phone_number = '080-9876-5432'
  u.password = SecureRandom.base58(24)
end

demo_users = [
  { email: 'ichiro@example.com', name: '佐藤 一郎', phone_number: '080-1111-2222' },
  { email: 'jiro@example.com', name: '鈴木 次郎', phone_number: '03-1234-5678' },
  { email: 'sakura@example.com', name: '高橋 さくら', phone_number: '090-3333-4444' },
].map do |attributes|
  User.find_or_create_by!(email: attributes[:email]) do |u|
    u.assign_attributes(attributes.except(:email).merge(password: SecureRandom.base58(24)))
  end
end
ichiro, jiro, sakura = demo_users

delivery_destinations = {
  user => { postal_code: '1500041', delivery_address: '東京都渋谷区神南1-1-1' },
  other_user => { postal_code: '1500043', delivery_address: '東京都渋谷区道玄坂2-2-2' },
  ichiro => { postal_code: '1500042', delivery_address: '東京都渋谷区宇田川町3-3-3 ひるどきビル5F' },
  jiro => { postal_code: '1500031', delivery_address: '東京都渋谷区桜丘町4-4-4' },
  sakura => { postal_code: '1500041', delivery_address: '東京都渋谷区神南5-5-5 202号室' },
}.transform_values do |destination|
  { delivery_area: DeliveryArea.find_by!(postal_code: destination[:postal_code]), delivery_address: destination[:delivery_address] }
end

[
  { user:, wday: 1, bento_type: :japanese, quantity: 1 },
  { user:, wday: 3, bento_type: :healthy, quantity: 2 },
  { user:, wday: 5, bento_type: :western, quantity: 1, active: false },
  { user: other_user, wday: 2, bento_type: :chinese, quantity: 1 },
  { user: other_user, wday: 3, bento_type: :healthy, quantity: 3 },
  { user: ichiro, wday: 1, bento_type: :western, quantity: 1 },
  { user: ichiro, wday: 4, bento_type: :western, quantity: 2 },
  { user: sakura, wday: 2, bento_type: :healthy, quantity: 1 },
  { user: sakura, wday: 5, bento_type: :healthy, quantity: 1 },
].each do |attributes|
  Subscription.find_or_create_by!(user: attributes[:user], wday: attributes[:wday]) do |subscription|
    subscription.assign_attributes(attributes.except(:user, :wday).merge(delivery_destinations[attributes[:user]]))
  end
end

def find_daily_menu(served_on, bento_type)
  DailyMenu.joins(:bento).find_by(served_on:, bentos: { bento_type: })
end

def create_manual_order!(customer, daily_menu, destination, quantity:, status: :ordered)
  order = customer.orders.build(daily_menu:, quantity:, status:, unit_price: daily_menu.bento.price, discount_per_unit: 0, **destination)
  order.assign_total_price
  order.save!
end

demo_days = Date.tomorrow..Date.current.end_of_month

# NOTE: 定期注文の生成をデモできるよう、明日から3日分（月〜水を想定）は生成せずに残す。
#       それ以降の日は、管理画面で生成したのと同じ注文（定期の割引単価付き）を作っておく
ungenerated_days = Date.tomorrow..(Date.tomorrow + 2)
(demo_days.to_a - ungenerated_days.to_a).each do |served_on|
  Subscription.active.where(wday: served_on.wday).preload(:user, :delivery_area).find_each do |subscription|
    daily_menu = find_daily_menu(served_on, subscription.bento_type)
    next if daily_menu.nil? || Order.exists?(subscription:, daily_menu:)

    subscription.build_order(daily_menu:).save!
  end
end

# NOTE: 花子は火曜の定期注文（1個）と手動の注文（3個）を合わせて1日3個を超えるため、
#       生成すると「1日の上限を超える」でスキップされる様子を見せられる
next_tuesday = ungenerated_days.find(&:tuesday?)
{ 'western' => 1, 'japanese' => 2 }.each do |bento_type, quantity|
  daily_menu = find_daily_menu(next_tuesday, bento_type)
  next if daily_menu.nil? || Order.exists?(user: other_user, daily_menu:)

  create_manual_order!(other_user, daily_menu, delivery_destinations[other_user], quantity:)
end

# NOTE: 毎日同じ注文にならないよう乱数で散らしつつ、流すたびに同じ結果になるよう乱数の種を固定している。
#       生成前の日は、生成すると作られる定期注文の個数も数に入れ、手動の注文で1日の上限を超えないようにしている
random = Random.new(20_261_207)
demo_days.each do |served_on|
  delivery_destinations.each do |customer, destination|
    next unless random.rand < (served_on.on_weekend? ? 0.2 : 0.6)

    daily_menu = find_daily_menu(served_on, Bento::BENTO_TYPES.keys.sample(random:))
    quantity = random.rand(1..2)
    status = random.rand < 0.1 ? :canceled : :ordered
    next if daily_menu.nil? || Order.exists?(user: customer, daily_menu:)

    pending_quantity = ungenerated_days.cover?(served_on) ? customer.subscriptions.active.where(wday: served_on.wday).sum(:quantity) : 0
    ordered_quantity = customer.orders.not_canceled.served_in(served_on).sum(:quantity) + pending_quantity
    next if status == :ordered && ordered_quantity + quantity > Order::DAILY_QUANTITY_LIMIT

    create_manual_order!(customer, daily_menu, destination, quantity:, status:)
  end
end

# NOTE: 献立一覧の「売り切れ」を見せるため、1週間以内でいちばん注文の多い献立を、注文済みの個数ちょうどの上限にしている
sold_out_menu = DailyMenu.served_in(Date.tomorrow..(Date.tomorrow + 6)).preload(:orders).max_by(&:ordered_quantity)
sold_out_menu&.update!(stock_limit: sold_out_menu.ordered_quantity)
