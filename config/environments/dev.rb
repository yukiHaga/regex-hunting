# AWS上の検証用環境。productionの設定を引き継ぎ、違う部分だけをここに書く。
# 手元のローカル環境はdevelopmentで、これとは別。

# 本番の値やdatabase.ymlの初期値で起動してしまわないよう、足りない環境変数があれば起動を止める
missing = %w[
  APP_HOST AWS_REGION DB_HOST DB_NAME DB_PASSWORD DB_USERNAME MAIL_FROM
  S3_BUCKET SECRET_KEY_BASE SMTP_ADDRESS SMTP_PASSWORD SMTP_USER_NAME
].select { |name| ENV[name].blank? }

# OAuthは使わないなら省略できる。使うなら、プロバイダーごとに3つともそろえる
%w[GITHUB GOOGLE].each do |provider|
  names = %w[KEY SECRET CALLBACK_URL].map { |suffix| "#{provider}_#{suffix}" }
  blanks = names.select { |name| ENV[name].blank? }
  missing.concat(blanks) if blanks.size < names.size
end

raise "dev環境に必要な環境変数がありません: #{missing.join(', ')}" if missing.any?

# 秘密情報はすべて環境変数で受け取る。共通のconfig/credentials.yml.encは読まない
Rails.application.config.credentials.content_path = Rails.root.join('config/credentials/dev.yml.enc')

require_relative 'production'
require_relative '../../lib/middleware/token_filtering_logger'

Rails.application.configure do
  config.active_storage.service = :amazon_dev

  config.log_level = :info
  config.logger = ActiveSupport::TaggedLogging.new(
    ActiveSupport::Logger.new($stdout, formatter: config.log_formatter)
  )

  # :infoでもパラメータ、URL、リダイレクト先はログに出るので、秘密情報と個人情報を伏せる
  config.filter_parameters += [/token/, /secret/, /email/, /\Acode\z/, /\Astate\z/]
  config.filter_redirect << /X-Amz-/i
  config.middleware.swap Rails::Rack::Logger, TokenFilteringLogger, config.log_tags

  # config/initializers/session_store.rbの設定は、application.rbでCookieStoreを直接追加しているため効いていない。
  # COOKIE_DOMAINを省略すると、productionと同じくAPIのホストだけで有効なCookieになる
  if ENV['COOKIE_DOMAIN'].present?
    config.middleware.swap ActionDispatch::Session::CookieStore, ActionDispatch::Session::CookieStore,
                           domain: ENV.fetch('COOKIE_DOMAIN')
  end

  config.action_mailer.smtp_settings = {
    address: ENV.fetch('SMTP_ADDRESS'),
    port: ENV['SMTP_PORT'].presence&.to_i || 587,
    domain: ENV.fetch('APP_HOST'),
    user_name: ENV.fetch('SMTP_USER_NAME'),
    password: ENV.fetch('SMTP_PASSWORD'),
    authentication: :login
  }

  # 初期データはproductionと同じものを使う
  config.after_initialize do
    SeedFu.fixture_paths = [Rails.root.join('db/fixtures').to_s, Rails.root.join('db/fixtures/production').to_s]
  end
end
