FactoryBot.define do
  factory :title do
    name { '見習いハンター' }
    release_condition { 'ユーザー登録に成功' }
  end
end
