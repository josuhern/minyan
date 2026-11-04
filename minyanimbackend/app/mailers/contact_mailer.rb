class ContactMailer < ActionMailer::Base
  default from: 'appminyanim@gmail.com'
  layout 'mailer'

  def contact_email(emailFrom, emailTo, contacto)
    @contacto = contacto
    @emailFrom = emailFrom
    @emailTo = emailTo
    mail(from: @emailFrom,to: @emailTo, subject: @contacto.subject)
    render json: @contacto, status: :created, location: @contacto
  end
end
