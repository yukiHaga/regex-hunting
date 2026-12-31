require 'rails_helper'
require 'open3'

# devとproductionは同じプロセスでは読み込めないので、別プロセスで起動して確かめる
RSpec::Matchers.define_negated_matcher :not_include, :include

RSpec.describe 'devとproductionの設定' do
  required = {
    'APP_HOST' => 'dev.example.com',
    'AWS_REGION' => 'us-west-2',
    'DB_HOST' => '127.0.0.1',
    'DB_NAME' => 'dev_db',
    'DB_PASSWORD' => 'db-secret',
    'DB_USERNAME' => 'dev_user',
    'MAIL_FROM' => 'noreply@dev.example.com',
    'S3_BUCKET' => 'dev-bucket',
    'SECRET_KEY_BASE' => 'a' * 64,
    'SMTP_ADDRESS' => 'smtp.dev.example.com',
    'SMTP_PASSWORD' => 'smtp-secret',
    'SMTP_USER_NAME' => 'smtp-user'
  }.freeze
  mail = %w[MAIL_FROM SMTP_ADDRESS SMTP_PASSWORD SMTP_USER_NAME].freeze
  optional = %w[
    COOKIE_DOMAIN CORS_ORIGINS SMTP_PORT
    GITHUB_KEY GITHUB_SECRET GITHUB_CALLBACK_URL GOOGLE_KEY GOOGLE_SECRET GOOGLE_CALLBACK_URL
  ].freeze

  define_method(:run_rails) do |rails_env, script, env = {}|
    aws = { 'AWS_EC2_METADATA_DISABLED' => 'true', 'AWS_ACCESS_KEY_ID' => 'from-sdk-default', 'AWS_SECRET_ACCESS_KEY' => 'dummy' }
    base = optional.index_with(nil).merge(required, aws, 'RAILS_ENV' => rails_env)
    Open3.capture2e(base.merge(env), Rails.root.join('bin/rails').to_s, 'runner', script, chdir: Rails.root.to_s)
  end

  %w[dev production].each do |rails_env|
    describe rails_env do
      it '環境ごとの値を環境変数から読む' do
        output, status = run_rails(rails_env, <<~'RUBY', 'GITHUB_KEY' => 'k', 'GITHUB_SECRET' => 's', 'GITHUB_CALLBACK_URL' => 'https://dev.example.com/cb')
          cors = ->(origin) {
            env = Rack::MockRequest.env_for('https://api.example.com/up', 'HTTP_ORIGIN' => origin)
            Rails.application.call(env)[1]['access-control-allow-origin']
          }
          bucket = ActiveStorage::Blob.service.bucket
          db = ActiveRecord::Base.connection_db_config.configuration_hash
          puts 'RESULT=' + {
            db: db.values_at(:host, :username, :password, :database),
            s3: [bucket.name, bucket.client.config.region, bucket.client.config.credentials.credentials.access_key_id],
            urls: [Rails.configuration.x.site_url, ActionMailer::Base.default_url_options[:host]],
            mail: [ApplicationMailer.default[:from], *ActionMailer::Base.smtp_settings.values_at(:address, :port, :user_name, :password)],
            github: [Sorcery::Controller::Config.github.key, Sorcery::Controller::Config.github.callback_url],
            cors: ['https://dev.example.com', 'https://www.regex-hunting.com', 'http://localhost:3001'].map(&cors),
            seeds: SeedFu.fixture_paths.map { |path| path.delete_prefix("#{Rails.root}/") },
            level: Rails.logger.level
          }.to_json
        RUBY

        expect(status).to be_success, output
        expect(JSON.parse(output[/RESULT=(.*)/, 1])).to eq(
          'db' => %w[127.0.0.1 dev_user db-secret dev_db],
          's3' => %w[dev-bucket us-west-2 from-sdk-default],
          'urls' => %w[https://dev.example.com/ dev.example.com],
          'mail' => ['noreply@dev.example.com', 'smtp.dev.example.com', 587, 'smtp-user', 'smtp-secret'],
          'github' => %w[k https://dev.example.com/cb],
          'cors' => ['https://dev.example.com', nil, nil],
          'seeds' => %w[db/fixtures db/fixtures/production],
          'level' => Logger::INFO
        )
      end

      it '必須の環境変数が足りなければ、名前をすべて示して起動しない' do
        output, status = run_rails(rails_env, 'puts :booted', required.keys.index_with('').merge('GOOGLE_KEY' => 'k'))

        expect(status).not_to be_success
        expect(output).not_to include('booted')
        names = required.keys - mail
        names += mail if rails_env == 'production'
        expect(output).to include("#{rails_env}環境に必要な環境変数がありません: #{[*names, 'GOOGLE_SECRET', 'GOOGLE_CALLBACK_URL'].join(', ')} (RuntimeError)")
      end

      it 'COOKIE_DOMAINを渡すと、セッションのCookieに反映される' do
        script = <<~'RUBY'
          response = Rack::MockRequest.new(Rails.application).get('https://api.dev.example.com/api/v1/current_user_logged_in')
          puts "COOKIE=#{response['set-cookie']}"
        RUBY

        default, = run_rails(rails_env, script)
        with_domain, = run_rails(rails_env, script, 'COOKIE_DOMAIN' => 'dev.example.com')
        expect(default[/COOKIE=.*/]).to include('_session_id=').and(not_include('domain='))
        expect(with_domain[/COOKIE=.*/]).to include('_session_id=', 'domain=dev.example.com')
      end

      it 'ログに秘密情報を出さず、ヘルスチェックだけHTTPSへリダイレクトしない' do
        output, status = run_rails(rails_env, <<~'RUBY')
          request = Rack::MockRequest.new(Rails.application)
          puts "UP=#{request.get('http://api.example.com/up').status}"
          puts "API=#{request.get('http://api.example.com/api/v1/start').status}"
          json = ->(params) { { 'CONTENT_TYPE' => 'application/json', input: params.to_json } }
          request.patch('https://api.example.com/api/v1/password_resets/LEAK1', json.(user: { password: 'LEAK2' }))
          request.post('https://api.example.com/api/v1/oauth/callback?code=LEAK3&state=LEAK4', json.(provider: 'none', code: 'LEAK5'))
          request.post('https://api.example.com/api/v1/password_resets', json.(email: 'LEAK6@example.com'))
        RUBY

        expect(status).to be_success, output
        expect(output).to include('UP=200', 'API=301', '/api/v1/password_resets/[FILTERED]', 'Processing by Api::V1::OauthsController')
        expect(output).not_to include('LEAK')
      end
    end
  end

  describe 'devのメール' do
    it '設定をまとめて省略すると、メールを送らずに処理を続ける' do
      output, status = run_rails('dev', <<~'RUBY', mail.index_with(nil))
        ActionMailer::Base.mail(from: 'from@example.com', to: 'to@example.com', subject: 'test', body: 'LEAK').deliver_now
        puts "SENT=#{ActionMailer::Base.perform_deliveries}"
      RUBY

      expect(status).to be_success, output
      expect(output).to include('SENT=false')
      expect(output).not_to include('LEAK')
    end

    it '一部だけ渡すと、足りない名前を示して起動しない' do
      output, status = run_rails('dev', 'puts :booted', 'SMTP_PASSWORD' => nil)

      expect(status).not_to be_success
      expect(output).to include('dev環境に必要な環境変数がありません: SMTP_PASSWORD')
    end
  end
end
