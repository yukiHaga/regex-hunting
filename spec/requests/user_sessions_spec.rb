require 'rails_helper'

RSpec.describe 'UserSessions', type: :request do
  let!(:user) { create(:user, name: 'ハンター', email: 'hunter@example.com') }

  describe 'POST /api/v1/login' do
    it 'ログインでき、プロフィールとCSRFトークンが返る' do
      login_as(user)

      expect(response).to have_http_status(:ok)
      expect(json).to eq(
        'session' => true,
        'user' => {
          'id' => user.id,
          'name' => 'ハンター',
          'email' => 'hunter@example.com',
          'open_rank' => true,
          'rank' => 1,
          'total_experience' => 0,
          'maximum_experience_per_rank' => 500,
          'temporary_experience' => 0,
          'active_title' => '見習いハンター',
          'image' => nil
        }
      )
      expect(response.headers['X-CSRF-Token']).to be_present
    end

    it 'パスワードが違うと404になる' do
      login_as(user, password: 'wrong-password')

      expect(response).to have_http_status(:not_found)
      expect(json).to eq(
        'errors' => { 'title' => 'Record Not Found', 'detail' => 'メールアドレスもしくはパスワードが不正です。' }
      )
    end

    it '更新前のRailsで作られたパスワードハッシュでもログインできる' do
      # sorcery 0.16.2 / bcrypt 3.1.16 で 'password1' から生成した値
      user.update_columns(
        crypted_password: '$2a$04$pc/FknLOTlaCtUvhjn3hPeSWQ0xW2oobAajA45WPdARojkgMnf4qa',
        salt: 'q_ZbaizcfxGRmi1ry79C'
      )
      login_as(user)

      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /api/v1/current_user_logged_in' do
    it 'ログイン中はユーザーが返る' do
      login_as(user)
      get api_v1_current_user_logged_in_path

      expect(response).to have_http_status(:ok)
      expect(json['session']).to be(true)
      expect(json['user']['id']).to eq(user.id)
    end

    it '未ログインではsessionがfalseになる' do
      get api_v1_current_user_logged_in_path

      expect(response).to have_http_status(:ok)
      expect(json).to eq('session' => false, 'user' => {})
      expect(response.headers['X-CSRF-Token']).to be_present
    end
  end

  describe 'DELETE /api/v1/logout' do
    it 'ログアウトすると未ログイン状態になる' do
      login_as(user)
      delete api_v1_logout_path, headers: csrf_headers

      expect(response).to have_http_status(:ok)
      expect(json).to eq('session' => false, 'user' => {})

      get api_v1_current_user_logged_in_path
      expect(json['session']).to be(false)
    end
  end

  describe 'CSRF対策' do
    it 'トークンが無いと処理されない' do
      login_as(user)
      delete api_v1_logout_path
      expect(response).to have_http_status(:internal_server_error)

      get api_v1_current_user_logged_in_path
      expect(json['session']).to be(true)
    end
  end

  describe 'CORS' do
    it '許可したオリジンにはcredentialsとX-CSRF-Tokenの公開が許可される' do
      get api_v1_current_user_logged_in_path, headers: { 'Origin' => 'http://localhost:3001' }

      expect(response.headers['Access-Control-Allow-Origin']).to eq('http://localhost:3001')
      expect(response.headers['Access-Control-Allow-Credentials']).to eq('true')
      expect(response.headers['Access-Control-Expose-Headers']).to eq('X-CSRF-Token')
    end

    it '許可していないオリジンには許可ヘッダーを返さない' do
      get api_v1_current_user_logged_in_path, headers: { 'Origin' => 'https://evil.example.com' }

      expect(response.headers['Access-Control-Allow-Origin']).to be_nil
    end
  end
end
