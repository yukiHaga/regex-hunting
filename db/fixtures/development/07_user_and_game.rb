# 手元の動作確認用のユーザーとゲームの記録。devとproductionでは作らない。
# 問題を参照するので、問題のファイルより後に読み込まれる番号にしている。
#
# hunter01@example.com 〜 hunter13@example.com / password1 でログインできる。
# もう一度実行すると、この13人の記録は最初の状態に戻る。ほかのユーザーには触れない。

# レベルが高い人ほど速い。名前、レベル、次のレベルまでの経験値、ランキングに載せるか
hunters = [
  ['タケル', 15, 900, true],
  ['ミナト', 13, 300, true],
  ['サクラ', 12, 1100, true],
  ['ハルカ', 10, 700, true],
  ['レン', 9, 200, true],
  ['アオイ', 8, 1000, true],
  ['ユウト', 6, 500, true],
  ['ヒナタ', 5, 300, true],
  ['ソラ', 4, 600, true],
  ['リク', 2, 400, true],
  ['メイ', 1, 200, true],
  ['ランキング非公開', 14, 600, false],
  ['まだ遊んでいない人', 1, 0, true]
]

today = Time.zone.today
base_times = { elementary: 60_000, intermediate: 90_000, advanced: 120_000 } # ミリ秒
question_ids = base_times.keys.index_with { |difficulty| Question.where(difficulty: difficulty).order(:id).pluck(:id) }
titles = Title.where(name: Title::REQUIRED_RANKS.keys).index_by(&:name)

ActiveRecord::Base.transaction do
  hunters.each.with_index(1) do |(name, rank, experience, open_rank), number|
    owned_titles = Title::REQUIRED_RANKS.select { |_, required_rank| required_rank <= rank }.keys

    # User.seedはバリデーションを通らず、パスワードが暗号化されないので使わない
    user = User.find_or_initialize_by(email: format('hunter%02d@example.com', number))
    user.update!(
      name: name,
      password: 'password1',
      password_confirmation: 'password1',
      rank: rank,
      # レベル1は500、以降は1レベルごとに100ずつ増える
      maximum_experience_per_rank: 500 + (100 * (rank - 1)),
      temporary_experience: experience,
      total_experience: (1...rank).sum { |r| 500 + (100 * (r - 1)) } + experience,
      active_title: owned_titles.last,
      open_rank: open_rank
    )

    user.game_managements.destroy_all
    user.release_titles.destroy_all

    owned_titles.each_with_index do |title, index|
      user.release_titles.create!(title: titles.fetch(title), release_date: today - ((owned_titles.size - 1 - index) * 5))
    end

    next if number == hunters.size

    # 今日を含む直近30日に記録を散らす。マイページは今月分だけを表示するので、今日は全難易度を遊んだことにする
    30.times do |days_ago|
      next unless days_ago.zero? || ((days_ago + number) % 3).zero?

      difficulties = days_ago.zero? ? base_times.keys : [base_times.keys[(days_ago + number) / 3 % 3]]
      difficulties.each do |difficulty|
        win = days_ago.zero? || days_ago % 5 != 0
        game = user.game_managements.create!(
          difficulty: difficulty,
          game_result: win ? :win : :lose,
          result_time: base_times[difficulty] + ((16 - rank) * 4_000) + (days_ago * 700) + (number * 10),
          play_date: today - days_ago
        )

        # 負けたゲームは、最後の3問を間違えたことにする
        ids = question_ids[difficulty]
        SolvedQuestion.insert_all!(
          ids.each_with_index.map do |question_id, index|
            judgement = win || index < ids.size - 3 ? :correct : :incorrect
            { game_management_id: game.id, question_id: question_id, judgement: judgement }
          end
        )
      end
    end
  end
end
