require "test_helper"

class MailersTest < ActionMailer::TestCase
  test "welcome email" do
    mail = ExampleMailer.sample_email(users(:member))

    assert_equal [ "Welcome to Minyanim", [ "appminyanim@gmail.com" ], [ "ana@example.com" ] ], [ mail.subject, mail.from, mail.to ]
    assert_match "Hello, Ana!", mail.text_part.body.to_s
    assert_match "Password: 123456", mail.text_part.body.to_s
    assert_match "Welcome to Minyanim!", mail.html_part.body.to_s
  end

  test "new password email" do
    mail = PasswordMailer.password_email(users(:member), "NEWPASS123")

    assert_equal [ "Hello from Minyanim", [ "ana@example.com" ] ], [ mail.subject, mail.to ]
    assert_match "Your new password is: NEWPASS123", mail.text_part.body.to_s
    assert_match "NEWPASS123", mail.html_part.body.to_s
  end
end
