class PasswordMailer < ActionMailer::Base
  default from: 'appminyanim@gmail.com'
  layout 'mailer'

  def password_email(user, newpassword)
    @user = user
    @newpassword = newpassword
    mail(to: @user.email, subject: 'Hello from Minyanim')
    render json: @user, status: :created, location: @user
  end
end
