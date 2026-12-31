# AWS上の検証用環境。手元のローカル環境はdevelopmentで、これとは別。
# 設定はproductionと同じで、環境ごとの違いは環境変数の値だけで表す。
require_relative 'production'

Rails.application.configure do
  # 初期データもproductionと同じものを使う
  config.after_initialize do
    SeedFu.fixture_paths = [Rails.root.join('db/fixtures').to_s, Rails.root.join('db/fixtures/production').to_s]
  end
end
