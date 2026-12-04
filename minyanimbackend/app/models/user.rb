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

  # Something@somewhere, with no spaces, control characters, or invisible characters of any script
  # (a no-break or zero-width space would make an address that looks like another).
  NOT_IN_EMAIL = '@\s\p{Z}\p{C}\p{Default_Ignorable_Code_Point}'.freeze
  EMAIL_FORMAT = /\A[^#{NOT_IN_EMAIL}]+@[^#{NOT_IN_EMAIL}]+\z/

  # The first key of the lock lock_email takes, which keeps its locks apart from any other advisory
  # lock of the database.
  EMAIL_LOCK = 0x55534552 # "USER"

  # A new account, and one whose email changes, needs a well-formed email that no other account has
  # in any case. An account keeps the email it has, whatever its form, while the email does not change.
  before_validation -> { self.email = email.strip if email.is_a?(String) && email_checked? }
  before_validation :lock_email, if: :email_checked?
  before_validation :lock_synagogue_and_user_type
  validates :email, presence: true, if: :email_checked?
  # 254 is the longest address mail can carry (RFC 5321); a much longer one would not fit the email index.
  validates :email, length: { maximum: 254 }, if: :email_checked?
  validates :email, format: { with: EMAIL_FORMAT }, if: -> { email_checked? && errors[:email].none? }
  validates :email, uniqueness: { case_sensitive: false }, if: -> { email_checked? && errors[:email].none? }
  # The maximum is bcrypt's, 72 bytes, which has_secure_password checks (config/locales/en.yml has its message).
  validates :password, length: { minimum: 8 }, allow_nil: true
  validate :password_is_not_guessable

  # Deactivating a member ends their sessions at once.
  after_update -> { sessions.delete_all }, if: -> { saved_change_to_active? && !active }

  # A deletion locks the member's row before it deletes the member's sessions and answers, in the
  # order of every write that ends the member's sessions (a deactivation, a password change, a password
  # chosen through a link: the row, then the sessions). In the other order each would wait for the
  # other, and the database would abort one. A write that waited finds the member gone. An answer
  # written at the same moment waits, or is waited for and destroyed with the others
  # (Minyanim#lock_user_and_pray). A member already deleted by another request has nothing to lock,
  # and its deletion goes on as before. The member's answers are locked next (Minyanim.lock_for_deletion).
  before_destroy -> { self.class.where(id: id).lock.pluck(:id); Minyanim.lock_for_deletion(minyanims) }, prepend: true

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
  # it), or else the only member whose email differs from it in case alone. Two accounts that differ
  # only in case were created before emails were compared ignoring case: neither matches then.
  # Nil when the email is blank, is not a string, or holds a NUL byte, which no stored email does
  # (the database cannot store one).
  def self.find_by_email(email)
    return unless email.is_a?(String) && email.present? && !email.include?("\0")

    find_by(email: email) || find_by(email: email.strip) ||
      where("LOWER(email) = LOWER(?)", email.strip).limit(2).to_a.then { it.first if it.one? }
  end

  # An email a link can be mailed to.
  def mailable? = email.is_a?(String) && email.match?(EMAIL_FORMAT)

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
    # An update waits for the member's row while a deletion holds it (before_destroy), and then finds no
    # row to change: the member is gone, and the update saved nothing.
    def _update_row(...)
      super.tap { raise ActiveRecord::RecordNotFound.new("User not found", self.class.name, :id, id) if it.zero? }
    end

    def email_checked? = new_record? || will_save_change_to_email?

    # The unique index on users.email compares exact emails: two requests that give one email in two
    # letter cases to two accounts at the same moment would both pass the uniqueness validation. Each
    # takes a lock on the lower-cased email until its transaction ends (validation runs inside the
    # transaction of the save), so the second waits until the first has saved, and then finds the
    # email taken. A NUL byte cannot reach the database; such an email has its error already.
    def lock_email
      return unless email.is_a?(String) && email.present? && !email.include?("\0")

      sql = self.class.sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?, hashtext(LOWER(?)))", EMAIL_LOCK, email ])
      self.class.with_connection { it.execute(sql) }
    end

    # The users table has no foreign keys. A synagogue or user type deleted while a member is written
    # into it or out of it would leave the member without one, or lose the member: the deletion destroys
    # the members it finds, and then its row. A new member, and one moved to another synagogue or user
    # type, holds a key-share lock on that row, and on the one it leaves, until its transaction ends
    # (validation runs inside the transaction of the save); the deletion first locks the row it deletes
    # (Synagogue, UserType). Whichever locks first, the other waits. A deletion that waited finds the
    # member where the write put it: it destroys a member written into its row, and not one moved out.
    # A write that waited finds the row gone: written into it, the association's validation answers
    # "must exist"; moved out of it, the member was destroyed with it, and the write raises
    # RecordNotFound. A record given as an object would be trusted by that validation, so it is read
    # again by its id. Synagogues before user types, and each by id, always.
    def lock_synagogue_and_user_type
      moved_out = false
      { synagogue: Synagogue, user_type: UserType }.each do |name, model|
        attribute = :"#{name}_id"
        next unless new_record? || will_save_change_to_attribute?(attribute)

        left = attribute_in_database(attribute) if persisted?
        model.where(id: [ self[attribute], left ].compact).order(:id).lock("FOR KEY SHARE").pluck(:id)
        moved_out ||= !left.nil?
        association(name).reset unless self[attribute].nil? || model.exists?(self[attribute])
      end
      raise ActiveRecord::RecordNotFound.new("User not found", self.class.name, :id, id) if moved_out && !self.class.exists?(id)
    end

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
