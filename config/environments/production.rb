# productionとdevで使う設定(dev.rbがこのファイルを読み込む)。環境ごとに変わる値は環境変数で受け取る。

# 足りないまま起動して後から失敗しないよう、必要な環境変数がなければ起動を止める
required = %w[APP_HOST AWS_REGION DB_HOST DB_NAME DB_PASSWORD DB_USERNAME S3_BUCKET SECRET_KEY_BASE]
mail = %w[MAIL_FROM SMTP_ADDRESS SMTP_PASSWORD SMTP_USER_NAME]

# 使わない機能の値は、まとめて省略できる。使うなら、組ごとにすべてそろえる
optional_groups = %w[GITHUB GOOGLE].map { |provider| %w[KEY SECRET CALLBACK_URL].map { |suffix| "#{provider}_#{suffix}" } }

# メールを省略できるのはdevだけ。productionでは、届かないまま公開しないように必須にする
Rails.env.production? ? required += mail : optional_groups << mail

missing = required.select { |name| ENV[name].blank? }
optional_groups.each do |names|
  blanks = names.select { |name| ENV[name].blank? }
  missing.concat(blanks) if blanks.size < names.size
end

raise "#{Rails.env}環境に必要な環境変数がありません: #{missing.join(', ')}" if missing.any?

require_relative '../../lib/middleware/token_filtering_logger'

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.cache_classes = true

  # Eager load code on boot. This eager loads most of Rails and
  # your application in memory, allowing both threaded web servers
  # and those relying on copy on write to perform better.
  # Rake tasks automatically ignore this option for performance.
  config.eager_load = true

  # Full error reports are disabled and caching is turned on.
  config.consider_all_requests_local = false

  # Disable serving static files from the `/public` folder by default since
  # Apache or NGINX already handles this.
  config.public_file_server.enabled = ENV['RAILS_SERVE_STATIC_FILES'].present?

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.action_controller.asset_host = 'http://assets.example.com'

  # Specifies the header that your server uses for sending files.
  # config.action_dispatch.x_sendfile_header = 'X-Sendfile' # for Apache
  # config.action_dispatch.x_sendfile_header = 'X-Accel-Redirect' # for NGINX

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :amazon

  # Mount Action Cable outside main process or domain.
  # config.action_cable.mount_path = nil
  # config.action_cable.url = 'wss://example.com/cable'
  # config.action_cable.allowed_request_origins = [ 'http://example.com', /http:\/\/example.*/ ]

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # ロードバランサーのヘルスチェックはHTTPで届くので、HTTPSへのリダイレクトから外す
  config.ssl_options = { redirect: { exclude: ->(request) { request.path == '/up' } } }

  config.log_level = :info

  # Prepend all log lines with the following tags.
  config.log_tags = [:request_id]

  # Use a different cache store in production.
  # config.cache_store = :mem_cache_store

  # Use a real queuing backend for Active Job (and separate queues per environment).
  # config.active_job.queue_adapter     = :resque
  # config.active_job.queue_name_prefix = "regex_hunting_production"

  config.action_mailer.perform_caching = false

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Send deprecation notices to registered listeners.
  config.active_support.deprecation = :notify

  # Use default logging formatter so that PID and timestamp are not suppressed.
  config.log_formatter = ::Logger::Formatter.new

  # ECSでログを集められるよう、標準出力に出す
  config.logger = ActiveSupport::TaggedLogging.new(
    ActiveSupport::Logger.new($stdout, formatter: config.log_formatter)
  )

  # :infoでもパラメータ、URL、リダイレクト先はログに出るので、秘密情報と個人情報を伏せる
  config.filter_parameters += [/token/, /secret/, /email/, /\Acode\z/, /\Astate\z/]
  config.filter_redirect << /X-Amz-/i
  config.middleware.swap Rails::Rack::Logger, TokenFilteringLogger, config.log_tags

  # config/initializers/session_store.rbの設定は、application.rbでCookieStoreを直接追加しているため効いていない。
  # COOKIE_DOMAINを省略すると、APIのホストだけで有効なCookieになる
  if ENV['COOKIE_DOMAIN'].present?
    config.middleware.swap ActionDispatch::Session::CookieStore, ActionDispatch::Session::CookieStore,
                           domain: ENV.fetch('COOKIE_DOMAIN')
  end

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Inserts middleware to perform automatic connection switching.
  # The `database_selector` hash is used to pass options to the DatabaseSelector
  # middleware. The `delay` is used to determine how long to wait after a write
  # to send a subsequent read to the primary.
  #
  # The `database_resolver` class is used by the middleware to determine which
  # database is appropriate to use based on the time delay.
  #
  # The `database_resolver_context` class is used by the middleware to set
  # timestamps for the last write to the primary. The resolver uses the context
  # class timestamps to determine how long to wait before reading from the
  # replica.
  #
  # By default Rails will store a last write timestamp in the session. The
  # DatabaseSelector middleware is designed as such you can define your own
  # strategy for connection switching and pass that into the middleware through
  # these configuration options.
  # config.active_record.database_selector = { delay: 2.seconds }
  # config.active_record.database_resolver = ActiveRecord::Middleware::DatabaseSelector::Resolver
  # config.active_record.database_resolver_context = ActiveRecord::Middleware::DatabaseSelector::Resolver::Session
  # フロントのURL。メール内のリンクとCORSの許可に使う
  config.x.site_url = "https://#{ENV.fetch('APP_HOST')}/"

  config.action_mailer.default_url_options = { host: ENV.fetch('APP_HOST') }
  if ENV['SMTP_ADDRESS'].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: ENV.fetch('SMTP_ADDRESS'),
      port: ENV['SMTP_PORT'].presence&.to_i || 587,
      domain: ENV.fetch('APP_HOST'),
      user_name: ENV.fetch('SMTP_USER_NAME'),
      password: ENV.fetch('SMTP_PASSWORD'),
      authentication: :login
    }
  else
    # メールの設定を省略したdevでは、送信せずに処理を続ける
    config.action_mailer.perform_deliveries = false
  end
end
