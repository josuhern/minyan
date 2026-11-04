class ExampleMailer < ActionMailer::Base
  default from: 'appminyanim@gmail.com'
  layout 'mailer'

  def sample_email(user)
    @user = user
    mail(to: @user.email, subject: 'Welcome to Minyanim')
    render json: @user, status: :created, location: @user
  end
end
