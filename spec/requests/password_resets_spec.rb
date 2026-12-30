require 'rails_helper'

RSpec.describe 'PasswordResets', type: :request do
  let!(:user) { create(:user) }

  before { ActionMailer::Base.deliveries.clear }

  describe 'POST /api/v1/password_resets' do
    it '再設定用リンクを含むメールを送る' do
      post api_v1_password_resets_path, as: :json, params: { email: user.email }

      expect(response).to have_http_status(:ok)
      expect(response.body).to be_empty

      mail = ActionMailer::Base.deliveries.last
      token = user.reload.reset_password_token
      expect(token).to be_present
      expect(mail.to).to eq([user.email])
      expect(mail.subject).to eq('パスワード再設定のお知らせ')
      expect(mail.text_part.decoded).to include("http://localhost:3001/users/password/edit?token=#{token}")
      expect(mail.html_part.decoded).to include("http://localhost:3001/users/password/edit?token=#{token}")
    end

    it '登録されていないメールアドレスでも200を返し、メールは送らない' do
      post api_v1_password_resets_path, as: :json, params: { email: 'unknown@example.com' }

      expect(response).to have_http_status(:ok)
      expect(ActionMailer::Base.deliveries).to be_empty
    end
  end

  describe 'PATCH /api/v1/password_resets/:token' do
    def reset_password(token, password, confirmation = password)
      patch api_v1_password_reset_path(token), as: :json, params: {
        user: { password: password, password_confirmation: confirmation }
      }
    end

    before { user.generate_reset_password_token! }

    it '新しいパスワードでログインでき、トークンは使えなくなる' do
      token = user.reset_password_token
      reset_password(token, 'new-password1')
      expect(response).to have_http_status(:ok)

      login_as(user, password: 'password1')
      expect(response).to have_http_status(:not_found)
      login_as(user, password: 'new-password1')
      expect(response).to have_http_status(:ok)

      reset_password(token, 'another-password1')
      expect(response).to have_http_status(:not_found)
    end

    it '短いパスワードや確認用との不一致では変更されない' do
      [%w[short short], %w[new-password1 different1]].each do |password, confirmation|
        reset_password(user.reset_password_token, password, confirmation)
        expect(response).to have_http_status(:bad_request)
        expect(json['errors']).to be_present
      end

      login_as(user, password: 'password1')
      expect(response).to have_http_status(:ok)
    end

    it '存在しないトークンでは404になる' do
      reset_password('unknown-token', 'new-password1')

      expect(response).to have_http_status(:not_found)
    end
  end
end
