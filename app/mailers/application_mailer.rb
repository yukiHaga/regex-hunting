class ApplicationMailer < ActionMailer::Base
  # productionではMAIL_FROMが必須。省略したdevでは、メールを送らない
  default from: ENV['MAIL_FROM'].presence || 'noreply@example.com'
  layout 'mailer'
end
