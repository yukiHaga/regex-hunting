require 'rails_helper'

# ログインユーザーは存在しないとする
RSpec.describe 'GameManagement', type: :request do
  # 初級編の問題
  let!(:elementary_question) { create(:question, :elementary) }

  # 初級編のモンスター
  let!(:elementary_monster) { create(:monster, :elementary) }

  # game_managements#startのテスト
  # ゲーム用ユーザーは用意してないので、値があっているかチェックする
  # リクエストスペックは、ステータスコードとレスポンスボディを返す
  describe 'GET /api/v1/start&difficulty=elementary' do
    it 'game_start_data' do
      get api_v1_start_path(difficulty: :elementary)
      json = JSON.parse(response.body)
      expect(response).to have_http_status(200)

      # game_management
      expect(json['game_management']['difficulty']).to eq('elementary')
      expect(json['game_management']['game_result']).to eq('progress')
      expect(json['game_management']['result_time']).to eq(0.0)
      expect(json['game_management']['play_date']).to eq(Time.zone.today.to_s)

      # question
      expect(json['questions'][0]['commentary']).to eq(elementary_question.attributes['commentary'])
      expect(json['questions'][0]['difficulty']).to eq(elementary_question.attributes['difficulty'])
      expect(json['questions'][0]['hint']).to eq(elementary_question.attributes['hint'])
      expect(json['questions'][0]['sample_answer']).to eq(elementary_question.attributes['sample_answer'])
      expect(json['questions'][0]['sentence']).to eq(elementary_question.attributes['sentence'])
      expect(json['questions'][0]['target_sentence']).to eq(elementary_question.attributes['target_sentence'])

      # monster
      expect(json['monster']['name']).to eq(elementary_monster.attributes['name'])
      expect(json['monster']['max_hp']).to eq(elementary_monster.attributes['max_hp'])
      expect(json['monster']['attack']).to eq(elementary_monster.attributes['attack'])
      expect(json['monster']['defence']).to eq(elementary_monster.attributes['defence'])
      expect(json['monster']['difficulty']).to eq(elementary_monster.attributes['difficulty'])

      # ゲームで使用するuser
      expect(json['user']['rank']).to eq(1)
      expect(json['user']['total_experience']).to eq(0)
      expect(json['user']['maximum_experience_per_rank']).to eq(500)
      expect(json['user']['temporary_experience']).to eq(0)
      expect(json['user']['prev_temporary_experience']).to eq(0)
      expect(json['user']['active_title']).to eq('見習いハンター')
    end
  end

  describe 'GET /api/v1/start (ログイン中)' do
    it 'ログインユーザーのステータスを返す' do
      user = create(:user, rank: 3, temporary_experience: 40)
      login_as(user)
      get api_v1_start_path(difficulty: :elementary)

      expect(json['game_management']['user_id']).to eq(user.id)
      expect(json['user']).to eq(
        'rank' => 3,
        'total_experience' => 0,
        'maximum_experience_per_rank' => 500,
        'temporary_experience' => 40,
        'active_title' => '見習いハンター',
        'prev_temporary_experience' => 40
      )
    end
  end

  describe 'POST /api/v1/finish' do
    let(:user) { create(:user) }
    let(:incorrect_question) { create(:question, :elementary) }

    def finish(current_user:, headers: csrf_headers)
      post api_v1_finish_path, as: :json, headers: headers, params: {
        game_management: { difficulty: 'elementary', game_result: 'win', result_time: 12_000 },
        judgement: {
          correct: [{ question: { id: elementary_question.id } }],
          incorrect: [{ question: { id: incorrect_question.id } }]
        },
        current_user: current_user
      }
    end

    def status(rank: 1, temporary: 100)
      { rank: rank, total_experience: 600, maximum_experience_per_rank: 500, temporary_experience: temporary }
    end

    it '未ログインでは保存せずに200を返す' do
      expect { finish(current_user: status) }.not_to change(GameManagement, :count)

      expect(response).to have_http_status(:ok)
      expect(json).to eq('send_game_data' => true)
    end

    it 'ゲーム結果、解答、経験値を保存する' do
      login_as(user)
      expect { finish(current_user: status) }.to change(user.game_managements, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(json).to include('send_game_data' => true, 'session' => true)
      expect(json['user']).to include('rank' => 1, 'temporary_experience' => 100, 'rank_up' => false)

      game = user.game_managements.last
      expect(game).to have_attributes(
        difficulty: 'elementary', game_result: 'win', result_time: 12_000.0, play_date: Time.zone.today
      )
      expect(game.solved_questions.map { |solved| [solved.question_id, solved.judgement] })
        .to contain_exactly([elementary_question.id, 'correct'], [incorrect_question.id, 'incorrect'])
    end

    it 'レベルアップすると称号を解放する' do
      title = create(:title, name: '一人前ハンター', release_condition: 'レベルが2に到達')
      login_as(user)
      finish(current_user: status(temporary: 500))

      expect(response).to have_http_status(:created)
      expect(json['user']).to include(
        'rank' => 2, 'maximum_experience_per_rank' => 600, 'temporary_experience' => 0,
        'active_title' => '一人前ハンター', 'rank_up' => true
      )
      expect(user.reload.has_titles).to eq([title])
    end

    it '称号の対象外のレベルでは称号を変えない' do
      login_as(user)
      finish(current_user: status(rank: 2, temporary: 500))

      expect(json['user']).to include('rank' => 3, 'active_title' => '見習いハンター', 'rank_up' => true)
      expect(user.reload.has_titles).to be_empty
    end

    it 'CSRFトークンが無いと保存されない' do
      login_as(user)

      expect { finish(current_user: status, headers: {}) }.not_to change(GameManagement, :count)
      expect(response).to have_http_status(:internal_server_error)
    end
  end
end
