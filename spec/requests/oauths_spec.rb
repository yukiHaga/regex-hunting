require 'rails_helper'

# プロバイダとの通信だけをモックし、ユーザーの検索・作成はsorceryの実装を通す
RSpec.describe 'Oauths', type: :request do
  let!(:title) { create(:title) }

  def stub_provider(name, uid:, user_info:)
    provider = Sorcery::Controller::Config.public_send(name)
    allow(provider).to receive(:process_callback).and_return('access-token')
    allow(provider).to receive(:get_user_hash).and_return({ uid: uid, user_info: user_info })
  end

  def callback(provider)
    post api_v1_oauth_callback_path, as: :json, params: { provider: provider, code: 'code' }
  end

  {
    'google' => { 'email' => 'oauth@example.com', 'given_name' => 'OAuthユーザー' },
    'github' => { 'email' => 'oauth@example.com', 'login' => 'OAuthユーザー' }
  }.each do |provider, user_info|
    it "#{provider}の初回はユーザーを作成し、2回目は同じユーザーでログインする" do
      stub_provider(provider, uid: '12345', user_info: user_info)

      expect { callback(provider) }.to change(User, :count).by(1).and change(Authentication, :count).by(1)
      expect(response).to have_http_status(:ok)
      expect(json['session']).to be(true)
      expect(json['user']).to include('name' => 'OAuthユーザー', 'email' => 'oauth@example.com')
      expect(response.headers['X-CSRF-Token']).to be_present
      expect(User.last.has_titles).to eq([title])

      expect { callback(provider) }.not_to change(User, :count)
      expect(response).to have_http_status(:ok)

      get api_v1_current_user_logged_in_path
      expect(json['user']['id']).to eq(User.last.id)
    end
  end

  it '同じメールアドレスのユーザーが既にいると400になる' do
    create(:user, email: 'oauth@example.com')
    stub_provider('google', uid: '12345', user_info: { 'email' => 'oauth@example.com', 'given_name' => 'x' })

    expect { callback('google') }.not_to change(User, :count)
    expect(response).to have_http_status(:bad_request)
    expect(json).to eq('session' => false, 'user' => {})
  end
end
