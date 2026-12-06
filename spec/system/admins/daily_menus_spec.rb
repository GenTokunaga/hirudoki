describe '日別献立の管理', type: :system do
  before do
    sign_in create(:admin), scope: :admin
  end

  it '献立を登録すると、その月の表の提供日と弁当タイプのマスに残数とあわせて表示されること' do
    create(:bento, name: '鮭の塩焼き弁当', bento_type: :japanese)

    visit admins_daily_menus_path
    click_link '献立を登録'
    fill_in '提供日', with: '2026-12-01'
    select '鮭の塩焼き弁当（和食）', from: '弁当'
    fill_in '提供数上限', with: '20'
    click_button '登録する'

    expect(page).to have_content '2026/12/01 鮭の塩焼き弁当の献立を登録しました。'
    expect(page).to have_css 'h2', text: '2026年12月'
    daily_menu = DailyMenu.find_by!(served_on: Date.new(2026, 12, 1))
    within "[data-test-id='served-on-2026-12-01']" do
      expect(page).to have_content '12/1(火)'
      expect(page).to have_css "[data-test-id='#{dom_id(daily_menu)}']", text: '鮭の塩焼き弁当'
      expect(page).to have_css "[data-test-id='unregistered-2026-12-01-western']", text: '未登録'
    end
    within "[data-test-id='#{dom_id(daily_menu)}']" do
      expect(page).to have_css "[data-test-id='stock-limit']", text: '20'
      expect(page).to have_css "[data-test-id='remaining-stock']", text: '20'
    end
  end

  it '同じ提供日に同じ弁当タイプの献立を 2 件目として登録できないこと' do
    create(:daily_menu, served_on: Date.new(2026, 12, 1), bento: create(:bento, bento_type: :japanese))
    create(:bento, name: '肉じゃが弁当', bento_type: :japanese)

    visit new_admins_daily_menu_path
    fill_in '提供日', with: '2026-12-01'
    select '肉じゃが弁当（和食）', from: '弁当'
    fill_in '提供数上限', with: '20'
    click_button '登録する'

    expect(page).to have_content '入力内容に誤りがあります。下記の項目を確認してください。'
    expect(page).to have_content '弁当は、2026/12/01 に同じ弁当タイプ（和食）の献立がすでにあるため選べません', count: 1
    expect(DailyMenu.count).to eq 1
  end

  it '未登録のマスから登録画面を開くと、その提供日が入力されていること' do
    visit admins_daily_menus_path(month: '2026-12')
    within("[data-test-id='unregistered-2026-12-03-chinese']") { click_link '登録' }

    expect(page).to have_field '提供日', with: '2026-12-03'
  end

  it '注文のない献立は編集画面から削除でき、表のマスが未登録に戻ること' do
    daily_menu = create(:daily_menu, served_on: Date.new(2026, 12, 1), bento: create(:bento, name: '鮭の塩焼き弁当', bento_type: :japanese))

    visit admins_daily_menus_path(month: '2026-12')
    click_link '鮭の塩焼き弁当'
    click_button '献立を削除'

    expect(page).to have_content '2026/12/01 鮭の塩焼き弁当の献立を削除しました。'
    expect(page).to have_css "[data-test-id='unregistered-2026-12-01-japanese']", text: '未登録'
    expect(page).to have_no_css "[data-test-id='#{dom_id(daily_menu)}']"
  end

  it '注文がある献立は削除できず、編集画面に理由が表示されること' do
    daily_menu = create(:daily_menu, served_on: Date.new(2026, 12, 1))
    create(:order, daily_menu:)

    visit edit_admins_daily_menu_path(daily_menu)
    click_button '献立を削除'

    expect(page).to have_content '注文が存在しているので削除できません'
    expect(page).to have_css 'h1', text: '献立の編集'
    expect(DailyMenu.exists?(daily_menu.id)).to be true
  end
end
