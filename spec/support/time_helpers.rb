RSpec.configure do |config|
  # 締切（10:00）の境界値テストでtravel_toを使うため
  config.include ActiveSupport::Testing::TimeHelpers
end
