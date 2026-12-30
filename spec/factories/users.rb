FactoryBot.define do
  factory :user do
    sequence(:name) { |n| "ハンター#{n}" }
    sequence(:email) { |n| "hunter#{n}@example.com" }
    password { 'password1' }
    password_confirmation { 'password1' }
  end
end
