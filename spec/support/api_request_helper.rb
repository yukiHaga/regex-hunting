module ApiRequestHelper
  def json
    JSON.parse(response.body)
  end

  def login_as(user, password: 'password1')
    post api_v1_login_path, params: { email: user.email, password: password }, as: :json
  end

  # フロントと同じく、APIのレスポンスヘッダーで受け取ったCSRFトークンを送る
  def csrf_headers
    get api_v1_current_user_logged_in_path
    { 'X-CSRF-Token' => response.headers['X-CSRF-Token'] }
  end
end

RSpec.configure do |config|
  config.include ApiRequestHelper, type: :request

  # 本番と同じくCSRF対策を有効にして検証する
  config.around(type: :request) do |example|
    original = ApplicationController.allow_forgery_protection
    ApplicationController.allow_forgery_protection = true
    example.run
  ensure
    ApplicationController.allow_forgery_protection = original
  end
end
