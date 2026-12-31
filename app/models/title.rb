class Title < ApplicationRecord
  # 称号を選べるようになるランク
  REQUIRED_RANKS = {
    '見習いハンター' => 1,
    '一人前ハンター' => 2,
    '玄人ハンター' => 4,
    'いにしえのハンター' => 6,
    '天才と呼ばれしハンター' => 8,
    '伝説のハンター' => 10,
    '無我の境地' => 12,
    '語り継がれし英雄' => 14
  }.freeze

  # ランクアップで解放する称号。見習いハンターは最初から持っている
  RANK_UP_REWARDS = REQUIRED_RANKS.except('見習いハンター').freeze

  has_many :release_titles, dependent: :destroy
  has_many :user, through: :release_titles
  validates :name, :release_condition, presence: true
end
