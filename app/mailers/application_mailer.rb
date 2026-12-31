class ApplicationMailer < ActionMailer::Base
  # devとproductionではMAIL_FROMが必須。省略できるのはdevelopmentとtestだけ
  default from: ENV['MAIL_FROM'].presence || 'noreply@example.com'
  layout 'mailer'
end
