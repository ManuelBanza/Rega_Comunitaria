class DeviseMailerPreview < ActionMailer::Preview
  # Preview the invitation email that gets sent to invited users
  def invitation_instructions
    user = User.new(
      email: "invited-user@example.com",
      invitation_token: "fake-token-for-preview",
      invited_by: User.new(email: "inviter@example.com")
    )

    Devise::Mailer.invitation_instructions(user, "fake-token-for-preview")
  end

  # Preview the password reset email
  def reset_password_instructions
    user = User.new(
      email: "user@example.com",
      reset_password_token: "fake-reset-token"
    )

    Devise::Mailer.reset_password_instructions(user, "fake-reset-token")
  end

  # Preview the password change confirmation email
  def password_change
    user = User.new(email: "user@example.com")

    Devise::Mailer.password_change(user)
  end

  # Preview the email change notification
  def email_changed
    user = User.new(email: "user@example.com")

    Devise::Mailer.email_changed(user)
  end
end
