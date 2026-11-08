# Sends the newly generated password after a "forgot password" request.
class PasswordMailer < ApplicationMailer
  def password_email(user, newpassword)
    @user = user
    @newpassword = newpassword
    mail(to: @user.email, subject: "Hello from Minyanim")
  end
end
