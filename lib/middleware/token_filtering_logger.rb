# パスワード再設定のトークンはURLのパスに入る。
# filter_parametersはパスを対象にしないので、リクエスト開始のログではここで伏せる。
class TokenFilteringLogger < Rails::Rack::Logger
  private

    def started_request_message(request)
      super.sub(%r{(/password_resets/)[^/?"]+}, '\1[FILTERED]')
    end
end
