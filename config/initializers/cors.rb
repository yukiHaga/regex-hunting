# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin AJAX requests.

# Read more: https://github.com/cyu/rack-cors

# credentials: trueを設定することで、フロント側でCookieを保持することができる
Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    # 省略時は、フロントのURLだけを許可する
    origins(*(ENV['CORS_ORIGINS'].presence || Rails.configuration.x.site_url.chomp('/')).split(',').map(&:strip))

    resource '*',
             headers: :any,
             expose: ['X-CSRF-Token'],
             methods: %i[get post put patch delete options head],
             credentials: true
  end
end
