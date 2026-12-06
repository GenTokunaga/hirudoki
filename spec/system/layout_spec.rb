describe '共通レイアウト', type: :system do
  it 'ヘッダーにサイト名とナビゲーションが表示されること' do
    visit new_user_session_path

    within 'header' do
      expect(page).to have_link 'ひるどき', href: root_path
      expect(page).to have_css "nav[aria-label='メインナビゲーション']"
    end
  end

  it 'ページタイトルにサイト名が入ること' do
    visit new_user_session_path

    expect(page).to have_title 'ログイン | ひるどき'
  end

  describe 'フラッシュメッセージ' do
    it '成功したときのメッセージが通知として表示されること' do
      user = create(:user, password: 'password123')

      visit new_user_session_path
      fill_in 'メールアドレス', with: user.email
      fill_in 'パスワード', with: 'password123'
      click_button 'ログイン'

      expect(page).to have_css "[role='alert']", text: 'ログインしました。'
    end

    it '失敗したときのメッセージが通知として表示されること' do
      visit new_user_session_path
      fill_in 'メールアドレス', with: 'nobody@example.com'
      fill_in 'パスワード', with: 'wrong-password'
      click_button 'ログイン'

      expect(page).to have_css "[role='alert']", text: 'メールアドレスまたはパスワードが違います。'
    end
  end

  describe 'ヘッダーのマイページ' do
    it '利用者のマイページでアカウント情報を確かめ、変更画面を開いてもマイページが現在地として表示されること' do
      sign_in create(:user, name: 'ひるどき 太郎', email: 'taro@example.com')

      visit root_path
      within('header') { click_link 'マイページ' }

      within("[data-test-id='account-info']") do
        expect(page).to have_content 'ひるどき 太郎'
        expect(page).to have_content 'taro@example.com'
      end

      click_link 'アカウント情報を変更する'

      expect(page).to have_css 'h1', text: 'アカウント情報の変更'
      within('header') do
        expect(page).to have_css "a[aria-current='page']", text: 'マイページ'
        expect(page).to have_no_css "a[aria-current='page']", exact_text: '注文'
      end
    end
  end

  describe '管理画面のハンバーガーメニュー' do
    # NOTE: 開閉は Bootstrap の JS で動くため本当は :js で押して確かめたいが、Chrome 158 では Capybara の後片付け
    #       （Storage.clearDataForOrigin に '*' を渡す）が失敗して Selenium のスペックが動かないため、
    #       ボタンが開く対象とメニューの中身を確かめている
    it 'メニューのボタンが管理画面のメニューを開く対象にしていて、メニューから移動した先が現在地になること' do
      sign_in create(:admin), scope: :admin

      visit admins_orders_path

      within 'header' do
        expect(find_button('メニュー')['aria-controls']).to eq 'admin-menu'
        within('#admin-menu') { click_link '弁当' }
      end

      expect(page).to have_css 'h1', text: '弁当'
      within('#admin-menu') do
        expect(page).to have_css "a[aria-current='page']", text: '弁当'
        expect(page).to have_no_css "a[aria-current='page']", text: '注文'
      end
    end

    it 'メニューの項目が業務・販売管理・ユーザー管理に分けて並ぶこと' do
      sign_in create(:admin), scope: :admin

      visit admins_orders_path

      within('#admin-menu') do
        expect(all('h3').map(&:text)).to eq %w[業務 販売管理 ユーザー管理]
        within("section[aria-labelledby='admin-menu-daily']") do
          expect(all('a').map(&:text)).to eq %w[注文 製造・配達]
        end
        within("section[aria-labelledby='admin-menu-catalog']") do
          expect(all('a').map(&:text)).to eq %w[弁当 献立 定期注文 配達エリア]
        end
        within("section[aria-labelledby='admin-menu-accounts']") do
          expect(all('a').map(&:text)).to eq %w[利用者 マイページ]
        end
      end
    end
  end

  describe '定期注文の吹き出し' do
    it '利用者がトップページを開くと、ヘッダーの定期注文のそばに割引の吹き出しが表示されること' do
      sign_in create(:user)

      visit root_path

      within 'header' do
        expect(page).to have_css "[data-test-id='subscription-balloon']", text: '通常の注文より50円お得！'
      end
    end

    it 'トップページ以外では吹き出しが表示されないこと' do
      sign_in create(:user)

      visit subscriptions_path

      expect(page).to have_css 'h1', text: '定期注文'
      expect(page).to have_no_css "[data-test-id='subscription-balloon']"
    end

    it '管理画面では吹き出しが表示されないこと' do
      sign_in create(:admin), scope: :admin

      visit admins_orders_path

      expect(page).to have_link '定期注文'
      expect(page).to have_no_css "[data-test-id='subscription-balloon']"
    end
  end

  describe 'ナビゲーションの現在地表示' do
    it '表示中のページのリンクだけに aria-current="page" が付くこと' do
      visit new_user_session_path

      within 'header' do
        expect(page).to have_css "a[aria-current='page']", text: 'ログイン'
        expect(page).to have_no_css "a[aria-current='page']", exact_text: '注文'
        expect(page).to have_no_css "a[aria-current='page']", text: '新規登録'
        expect(page).to have_no_link '定期注文'
      end
    end

    it 'ログイン中は注文の右隣に定期注文が表示され、定期注文の画面ではそれだけが現在地になること' do
      sign_in create(:user)

      visit subscriptions_path

      within 'header' do
        expect(all('.header-nav-label').map(&:text)).to eq %w[注文 定期注文 マイページ]
        expect(page).to have_css "a[aria-current='page']", text: '定期注文'
        expect(page).to have_no_css "a[aria-current='page']", exact_text: '注文'
        expect(page).to have_no_css "a[aria-current='page']", text: 'マイページ'
      end
    end
  end
end
