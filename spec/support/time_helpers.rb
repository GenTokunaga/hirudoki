RSpec.configure do |config|
  # NOTE: system spec では画面の操作に時刻を渡せない（コントローラーが Time.current を使う）ため、travel_to で現在時刻を固定している
  config.include ActiveSupport::Testing::TimeHelpers
end
