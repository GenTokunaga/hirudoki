describe '定期注文の生成', type: :system do
  before do
    travel_to Time.zone.local(2026, 12, 1, 12, 0)
  end

  it '対象日を指定して生成すると、その日の状況の画面に移り、再読み込みや再実行をしても同じ内容が表示されること' do
    create(:daily_menu, served_on: Date.new(2026, 12, 2), bento: create(:bento, name: '彩り野菜弁当', bento_type: :healthy))
    user = create(:user, name: '定期 花子')
    create(:subscription, user:, wday: 3, bento_type: :healthy, quantity: 2)
    create(:subscription, user: create(:user, name: '献立なし 次郎'), wday: 3, bento_type: :chinese)
    sign_in create(:admin), scope: :admin

    visit admins_bentos_path
    click_link '定期注文'
    fill_in '対象日', with: '2026-12-02'
    click_button '定期注文を生成する'

    expect(page).to have_content '12/2(水) 提供分の定期注文を生成しました。今回新しく作った注文は 1 件です。'
    expect(page).to have_current_path admins_subscription_order_generation_path(served_on: '2026-12-02')
    expect(page).to have_css "a[aria-current='page']", text: '定期注文'

    visit current_url

    expect(page).to have_css 'h2', text: '12/2(水) 提供分の状況'
    expect(page).to have_no_content '定期注文を生成しました'
    within "[data-test-id='generated-orders']" do
      expect(page).to have_content '定期 花子'
      expect(page).to have_content '彩り野菜弁当'
      expect(page).to have_content '2 個'
      expect(page).to have_content '注文済'
    end
    within "[data-test-id='generation-skips']" do
      expect(page).to have_content '献立なし 次郎'
      expect(page).to have_content '同じ弁当タイプの販売中の献立がない'
    end
    expect(page).to have_no_css "[data-test-id='pending-subscriptions']"

    click_button '定期注文を生成する'

    expect(page).to have_content '今回新しく作った注文は 0 件です（すでに生成済みの 1 件は作り直していません）。'
    expect(page).to have_css 'h3', text: '生成した注文（1 件）'

    sign_in user
    visit mypage_path
    expect(page).to have_content '12/2(水)'
    expect(page).to have_content '彩り野菜弁当'
  end

  it '生成する前に状況の画面を開くと、まだ生成していない設定が表示されること' do
    create(:daily_menu, served_on: Date.new(2026, 12, 2), bento: create(:bento, bento_type: :healthy))
    create(:subscription, user: create(:user, name: '未生成 三郎'), wday: 3, bento_type: :healthy, quantity: 2)
    sign_in create(:admin), scope: :admin

    visit admins_subscription_order_generation_path(served_on: '2026-12-02')

    expect(page).to have_content '生成した注文はありません。'
    expect(page).to have_css "[data-test-id='pending-subscriptions']", text: '未生成 三郎（ヘルシー 2 個）'
  end

  it '対象日を指定せずに状況の画面を開くと、今日の状況が表示されること' do
    sign_in create(:admin), scope: :admin

    visit admins_subscription_order_generation_path

    expect(page).to have_css 'h2', text: '12/1(火) 提供分の状況'
  end

  it '土日を指定すると、生成 0 件と、土日は生成しない旨が表示されること' do
    sign_in create(:admin), scope: :admin

    visit new_admins_subscription_order_generation_path
    fill_in '対象日', with: '2026-12-05'
    click_button '定期注文を生成する'

    expect(page).to have_content '12/5(土) 提供分の定期注文を生成しました。今回新しく作った注文は 0 件です。'
    expect(page).to have_content '土日は配達がないため、定期注文は生成しません。'
  end

  it '過去の日付は指定できないこと' do
    sign_in create(:admin), scope: :admin

    visit new_admins_subscription_order_generation_path
    fill_in '対象日', with: '2026-11-30'
    click_button '定期注文を生成する'

    expect(page).to have_content '対象日に過去の日付は指定できません'
    expect(page).to have_no_content '定期注文を生成しました'
  end

  it '利用者は生成の画面を開けないこと' do
    sign_in create(:user)

    visit new_admins_subscription_order_generation_path

    expect(page).to have_content '管理者としてログインしてください。'
  end
end
