class User < ApplicationRecord
  # The password every account was created with before members chose their own. It is kept only to
  # recognise accounts that still have it; it never starts a session.
  INITIAL_PASSWORD = "123456".freeze
  INVITATION_EXPIRES_IN = 7.days
  PASSWORD_RESET_EXPIRES_IN = 2.hours

  belongs_to :user_type
  belongs_to :synagogue
  has_many :minyanims, dependent: :destroy
  has_many :sessions, dependent: :destroy

  # The built-in reset token is replaced by the two password links below.
  has_secure_password reset_token: false

  # Something@somewhere, with no spaces or control characters.
  EMAIL_FORMAT = /\A[^@\s[:cntrl:]]+@[^@\s[:cntrl:]]+\z/

  # A new account needs a well-formed email that no account has in any case. Accounts that exist keep
  # the email they have, whatever its form.
  before_validation -> { self.email = email.strip if email.is_a?(String) }, on: :create
  validates :email, presence: true, format: { with: EMAIL_FORMAT, allow_blank: true }, on: :create
  validates :email, uniqueness: { case_sensitive: false }, on: :create, if: -> { errors[:email].none? }
  validates :email, uniqueness: true, on: :update
  validates :password, length: { minimum: 8, maximum: 72 }, allow_nil: true
  validate :password_is_not_guessable

  # Deactivating a member ends their sessions at once.
  after_update -> { sessions.delete_all }, if: -> { saved_change_to_active? && !active }

  # A password link dies when the password changes (the salt changes), a newer link is sent, or the
  # email changes (a link mailed to a mistyped address must not open the corrected account).
  generates_token_for :invitation, expires_in: INVITATION_EXPIRES_IN do
    password_link_state
  end

  generates_token_for :password_reset, expires_in: PASSWORD_RESET_EXPIRES_IN do
    password_link_state
  end

  # The member of a password link that is still valid, or nil.
  def self.find_by_password_link(token)
    return unless token.is_a?(String) && token.present?

    find_by_token_for(:invitation, token) || find_by_token_for(:password_reset, token)
  end

  # The member with this email, as typed or without the spaces around it (as a new account stores
  # it). Nil when the email is blank, is not a string, or holds a NUL byte, which no stored email
  # does (the database cannot store one).
  def self.find_by_email(email)
    return unless email.is_a?(String) && email.present? && !email.include?("\0")

    find_by(email: email) || find_by(email: email.strip)
  end

  # bcrypt cannot hash a NUL byte. Such a password is kept unhashed, and validation refuses it.
  def password=(value)
    return super unless value.is_a?(String) && value.include?("\0")

    @password = value
  end

  # No stored password holds a NUL byte, and bcrypt raises on one.
  def authenticate(password)
    return false if password.is_a?(String) && password.include?("\0")

    super
  end

  # A member who never chose a password: added by an administrator, or still on the initial password.
  def invited? = password_set_at.nil?

  # Stamps the sending time, which cancels every earlier link, and returns a new link token:
  # an invitation (7 days) for a member who never chose a password, otherwise a reset (2 hours).
  def password_link_token
    update_column(:password_link_sent_at, Time.current)
    generate_token_for(invited? ? :invitation : :password_reset)
  end

  # Sets a password the member chose. Returns false, with errors, when it breaks a rule. Any
  # characters count, spaces too; an empty or missing password is blank (assigning "" would keep the
  # old one).
  def choose_password(password)
    self.password = password.is_a?(String) && !password.empty? ? password : nil
    self.password_set_at = Time.current
    save
  end

  # A password nobody learns, for a member who must choose theirs through an invitation.
  def assign_unknown_password
    self.password = SecureRandom.urlsafe_base64(32)
    self.password_set_at = nil
  end

  def root? = user_type&.name == UserType::ROOT
  def admin? = user_type&.name == UserType::ADMIN

  # Root sees every synagogue; everyone else only their own.
  def member_of?(synagogue_id) = root? || self.synagogue_id == synagogue_id

  def manages_synagogue?(synagogue_id) = root? || (admin? && self.synagogue_id == synagogue_id)

  # Admins manage the users of their synagogue, except Root accounts.
  def manages_user?(other) = root? || (admin? && other.synagogue_id == synagogue_id && !other.root?)

  # Root may hand out any role; Admins may hand out every role but Root.
  def can_assign_user_type?(user_type_id) = root? || UserType.where(id: user_type_id, name: UserType::ROOT).none?

  # The password hash and the password state never leave the server; `invited` says what a client needs.
  def serializable_hash(options = nil)
    options = (options || {}).dup
    options[:except] = Array(options[:except]) + %w[ password_digest password_set_at password_link_sent_at ]
    super(options).merge("invited" => invited?)
  end

  private
    def password_link_state
      [ password_salt&.last(10), password_link_sent_at&.utc&.iso8601(6), Digest::SHA256.hexdigest(email.to_s).first(16) ]
    end

    def password_is_not_guessable
      return if password.nil?

      if password.include?("\0")
        # The digest is missing only because this password cannot be hashed.
        errors.delete(:password, :blank)
        return errors.add(:password, "cannot contain a null character")
      end

      errors.add(:password, "cannot be #{INITIAL_PASSWORD}") if password == INITIAL_PASSWORD
      errors.add(:password, "cannot be your email") if email.present? && password.casecmp?(email)
    end
end
