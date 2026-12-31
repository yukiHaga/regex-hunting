class ApplicationMailer < ActionMailer::Base
  default from: Rails.env.dev? ? ENV.fetch('MAIL_FROM') : 'yukihaga598@gmail.com'
  layout 'mailer'
end
