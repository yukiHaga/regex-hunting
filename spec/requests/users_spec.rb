require 'rails_helper'

RSpec.describe 'Users', type: :request do
  let!(:title) { create(:title) }

  def register(overrides = {})
    post api_v1_users_path, as: :json, params: {
      user: {
        name: '新人', email: 'new@example.com', password: 'password1', password_confirmation: 'password1'
      }.merge(overrides)
    }
  end

  describe 'POST /api/v1/users' do
    it '登録するとログイン状態になり、最初の称号が付く' do
      expect { register }.to change(User, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json['session']).to be(true)
      expect(json['user']).to include('name' => '新人', 'email' => 'new@example.com', 'active_title' => '見習いハンター')
      expect(User.last.has_titles).to eq([title])

      get api_v1_current_user_logged_in_path
      expect(json['session']).to be(true)
    end

    it 'メールアドレスが重複していると404と専用の文言が返る' do
      create(:user, email: 'new@example.com')
      expect { register }.not_to change(User, :count)

      expect(response).to have_http_status(:not_found)
      expect(json['errors']['detail']).to eq('このメールアドレスは既に登録されています。')
    end

    it '短いパスワードや確認用との不一致では登録できない' do
      [
        { password: 'short', password_confirmation: 'short' },
        { password_confirmation: 'different1' }
      ].each do |invalid|
        expect { register(invalid) }.not_to change(User, :count)
        expect(response).to have_http_status(:not_found)
      end
    end

    it '許可していない属性は無視される' do
      register(role: 'admin', rank: 99)

      expect(User.last).to have_attributes(role: 'general', rank: 1)
    end
  end

  describe 'PATCH /api/v1/users/:user_id/account-settings' do
    let(:user) { create(:user) }
    let(:png) { Base64.strict_encode64("\x89PNG\r\n\x1a\n".b) }

    def update_account(image: { name: '' }, attributes: { name: '変更後' })
      patch api_v1_user_account_settings_path(user), as: :json, headers: csrf_headers,
                                                     params: { image: image, user: attributes }
    end

    it '未ログインでは403になる' do
      update_account

      expect(response).to have_http_status(:forbidden)
      expect(json).to eq('alert' => 'Please login first')
    end

    it '名前とランキング公開設定を変更できる' do
      login_as(user)
      update_account(attributes: { name: '変更後', open_rank: false })

      expect(response).to have_http_status(:ok)
      expect(json['user']).to include('name' => '変更後', 'open_rank' => false, 'image' => nil)
    end

    it 'PNG画像をアップロードでき、返ったURLから取得できる' do
      login_as(user)
      update_account(image: { name: 'icon.png', data: "data:image/png;base64,#{png}" })

      expect(response).to have_http_status(:ok)
      expect(user.reload.avatar).to be_attached

      get json['user']['image']
      expect(response).to have_http_status(:redirect)
      get response.location
      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('image/png')
    end

    it '画像を差し替えられる' do
      login_as(user)
      2.times do |n|
        update_account(image: { name: "icon#{n}.png", data: "data:image/png;base64,#{png}" })
        expect(response).to have_http_status(:ok)
      end

      expect(user.reload.avatar.filename.to_s).to eq('icon1.png')
    end

    it '画像以外のファイルは拒否される' do
      login_as(user)
      html = Base64.strict_encode64('<html><body>x</body></html>')
      update_account(image: { name: 'a.html', data: "data:image/png;base64,#{html}" })

      expect(response).to have_http_status(:bad_request)
      expect(json['errors']).to eq('title' => 'Bad Request', 'detail' => 'jpegまたはpng形式でアップロードしてください')
      expect(user.reload.avatar).not_to be_attached
    end

    it '1MBを超える画像は拒否される' do
      login_as(user)
      large = Base64.strict_encode64("\x89PNG\r\n\x1a\n".b + ('0' * 1.megabyte))
      update_account(image: { name: 'large.png', data: "data:image/png;base64,#{large}" })

      expect(response).to have_http_status(:bad_request)
      expect(json['errors']['detail']).to eq('1MB以内のファイルを選択してください')
      expect(user.reload.avatar).not_to be_attached
    end
  end

  describe 'PATCH /api/v1/users/:user_id/title-settings' do
    let(:user) { create(:user, rank: 2) }

    def change_title(title)
      patch api_v1_user_title_settings_path(user), as: :json, headers: csrf_headers, params: { select_title: title }
    end

    before { login_as(user) }

    it 'レベルを満たす称号に変更できる' do
      change_title('一人前ハンター')

      expect(response).to have_http_status(:ok)
      expect(json).to eq('session' => true, 'user' => { 'active_title' => '一人前ハンター' })
    end

    it 'レベルが足りない称号には変更できない' do
      change_title('玄人ハンター')

      expect(response).to have_http_status(:bad_request)
      expect(json).to eq('errors' => { 'display' => true, 'message' => '称号の変更に失敗しました。' })
      expect(user.reload.active_title).to eq('見習いハンター')
    end
  end
end
