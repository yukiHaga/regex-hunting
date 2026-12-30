source 'https://rubygems.org'

ruby file: '.ruby-version'

gem 'rails', '~> 8.1.4'

# Use MySQL as the database for Active Record
gem 'mysql2', '~> 0.5'

# Use Puma as the app server
gem 'puma', '~> 8.2'

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

# Use Rack CORS for handling Cross-Origin Resource Sharing (CORS), making cross-origin AJAX possible
gem 'rack-cors'

# User authentication
gem 'sorcery', '~> 0.19.0'

# 環境ごとに分けて定数を使用するためのgem
gem 'config'

# シリアライザー
gem 'active_model_serializers', '~> 0.10.16'

# seed_fu
gem 'seed-fu'

# new Relic
gem 'newrelic_rpm'

# Sentry
gem 'sentry-rails'
gem 'sentry-ruby'

group :development, :test do
  # Call 'binding.break' anywhere in the code to stop execution and get a debugger console
  gem 'debug', require: 'debug/prelude'
  gem 'factory_bot_rails'
  # Use it to create data
  gem 'faker'
  gem 'rspec-rails', '~> 8.1'
end

group :development do
  # Detect vulnerable code
  gem 'brakeman', require: false
  # APIとクライアント側を一つのコマンドで動かす為に導入する。(rails start:development)
  gem 'foreman', require: false
  gem 'letter_opener_web', '~> 3.0'
  # config.file_watcher (EventedFileUpdateChecker) が使用する
  gem 'listen', '~> 3.10'
  # Ruby code style checking and code formatting tool
  gem 'rubocop', require: false
  gem 'rubocop-rails', require: false
end

group :production do
  # S3用のgem
  gem 'aws-sdk-s3', require: false
end
