require "test_helper"

class MailersTest < ActionMailer::TestCase
  test "welcome email carries no password" do
    mail = AccountMailer.welcome(users(:member))

    assert_equal [ "Welcome to Minyanim", [ "appminyanim@gmail.com" ], [ "ana@example.com" ] ], [ mail.subject, mail.from, mail.to ]
    assert_match "Hello, Ana!", mail.text_part.body.to_s
    assert_match "http://example.com/#/login", mail.text_part.body.to_s
    assert_match "Welcome to Minyanim", mail.html_part.body.to_s
    assert_no_match(/password:/i, mail.text_part.body.to_s)
  end

  test "invitation email" do
    mail = AccountMailer.invitation(users(:invited), "tok+en=")

    assert_equal [ "You were added to Beth Shalom on Minyanim", [ "appminyanim@gmail.com" ], [ "ira@example.com" ] ],
                 [ mail.subject, mail.from, mail.to ]
    [ mail.text_part, mail.html_part ].each do |part|
      assert_match "http://example.com/#/setPassword?token=tok%2Ben%3D", part.body.to_s
      assert_match "This link works once and for 7 days.", part.body.to_s
    end
  end

  test "password link email" do
    mail = AccountMailer.password_link(users(:member), "token")

    assert_equal [ "Choose a new password for Minyanim", [ "ana@example.com" ] ], [ mail.subject, mail.to ]
    [ mail.text_part, mail.html_part ].each do |part|
      assert_match "http://example.com/#/setPassword?token=token", part.body.to_s
      assert_match "This link works once and for 2 hours. If you did not ask for it, ignore this email.", part.body.to_s
    end
  end

  test "a password link email to a member who never chose a password says how long that link really lasts" do
    mail = AccountMailer.password_link(users(:legacy), "token")

    assert_match "This link works once and for 7 days.", mail.text_part.body.to_s
  end
end
