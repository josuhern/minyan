# Every email about a member's account. A password link opens the web app's "setPassword" page.
class AccountMailer < ApplicationMailer
  def welcome(user)
    @user = user
    @sign_in_url = "#{web_url}/#/login"
    mail(to: user.email, subject: "Welcome to Minyanim")
  end

  def invitation(user, token)
    @user = user
    @link = password_link_url(token)
    mail(to: user.email, subject: "You were added to #{user.synagogue.name} on Minyanim")
  end

  def password_link(user, token)
    @user = user
    @link = password_link_url(token)
    # A member who never chose a password gets a link of 7 days (an invitation's), whatever email carries it.
    @valid_for = user.invited? ? "7 days" : "2 hours"
    mail(to: user.email, subject: "Choose a new password for Minyanim")
  end

  private
    def web_url = Rails.configuration.x.web_url

    def password_link_url(token) = "#{web_url}/#/setPassword?token=#{ERB::Util.url_encode(token)}"
end
