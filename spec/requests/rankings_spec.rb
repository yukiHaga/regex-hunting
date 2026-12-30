require 'rails_helper'

RSpec.describe 'Rankings', type: :request do
  def play(user, difficulty, time, result: 'win')
    create(:game_management, difficulty, user: user, result_time: time, game_result: result)
  end

  it '難易度ごとに、各ユーザーの最速タイムを速い順で返す' do
    fast = create(:user, name: '速い')
    slow = create(:user, name: '遅い', rank: 3)
    hidden = create(:user, name: '非公開', open_rank: false)
    play(slow, :elementary, 3000)
    play(fast, :elementary, 5000)
    play(fast, :elementary, 1000)
    play(fast, :elementary, 500, result: 'lose')
    play(hidden, :elementary, 100)
    play(slow, :advanced, 2000)

    get api_v1_ranking_path

    expect(response).to have_http_status(:ok)
    expect(json['top_ten_elementary']).to eq(
      [
        { 'min_result_time' => 1000.0,
          'user' => { 'name' => '速い', 'rank' => 1, 'active_title' => '見習いハンター', 'image' => nil } },
        { 'min_result_time' => 3000.0,
          'user' => { 'name' => '遅い', 'rank' => 3, 'active_title' => '見習いハンター', 'image' => nil } }
      ]
    )
    expect(json['top_ten_intermediate']).to eq([])
    expect(json['top_ten_advanced'].size).to eq(1)
    expect(response.headers['X-CSRF-Token']).to be_present
  end

  it '上位10件までを返す' do
    11.times { |n| play(create(:user), :elementary, 1000 + n) }

    get api_v1_ranking_path

    expect(json['top_ten_elementary'].map { |row| row['min_result_time'] }).to eq((1000..1009).map(&:to_f))
  end
end
