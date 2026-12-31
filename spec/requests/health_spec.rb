require 'rails_helper'

RSpec.describe 'ヘルスチェック', type: :request do
  it 'DBに接続せず200を返す' do
    queries = []
    subscriber = ActiveSupport::Notifications.subscribe('sql.active_record') { |event| queries << event.payload[:sql] }
    get '/up'

    expect(response).to have_http_status(:ok)
    expect(queries).to be_empty
  ensure
    ActiveSupport::Notifications.unsubscribe(subscriber)
  end
end
