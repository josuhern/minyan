# Welcome email sent when an account is created.
class ExampleMailer < ApplicationMailer
  def sample_email(user)
    @user = user
    mail(to: @user.email, subject: "Welcome to Minyanim")
  end
end
