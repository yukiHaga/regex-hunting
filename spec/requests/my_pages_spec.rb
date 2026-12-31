require 'rails_helper'

RSpec.describe 'MyPages', type: :request do
  let(:user) { create(:user) }
  let(:today) { Time.zone.today }

  it '未ログインでは403になる' do
    get api_v1_user_my_page_path(user)

    expect(response).to have_http_status(:forbidden)
  end

  it '今月の学習状況と称号の一覧を返す' do
    owned = create(:title)
    create(:title, name: '一人前ハンター', release_condition: 'レベルが2に到達')
    user.release_titles.create!(title: owned, release_date: today)
    create(:game_management, :elementary, user: user, play_date: today, result_time: 1000)
    create(:game_management, :elementary, user: user, play_date: today, result_time: 3000)
    create(:game_management, :advanced, user: user, play_date: today, result_time: 2000, game_result: 'lose')
    create(:game_management, :elementary, user: user, play_date: today - 2.months, result_time: 1)
    create(:game_management, :elementary, user: create(:user), play_date: today, result_time: 1)

    login_as(user)
    get api_v1_user_my_page_path(user)

    expect(response).to have_http_status(:ok)
    expect(json).to eq(
      'game_frequencies_per_day' => { today.to_s => 3 },
      'total_time_per_difficulty' => { 'elementary' => 4000.0, 'advanced' => 2000.0 },
      'game_clear_count_per_difficulty' => { 'elementary' => 2 },
      'fast_time_per_difficulty' => { 'elementary' => 1000.0 },
      'owned_titles' => [
        { 'name' => '見習いハンター', 'release_condition' => 'ユーザー登録に成功', 'release_date' => today.to_s },
        { 'name' => '一人前ハンター', 'release_condition' => 'レベルが2に到達', 'release_date' => nil }
      ]
    )
  end
end
