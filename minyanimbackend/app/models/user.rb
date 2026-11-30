class User < ApplicationRecord
  DEFAULT_PASSWORD = "123456".freeze

  belongs_to :user_type
  belongs_to :synagogue
  has_many :minyanims, dependent: :destroy

  has_secure_password

  validates :email, uniqueness: true

  def root? = user_type&.name == UserType::ROOT
  def admin? = user_type&.name == UserType::ADMIN

  # Root sees every synagogue; everyone else only their own.
  def member_of?(synagogue_id) = root? || self.synagogue_id == synagogue_id

  def manages_synagogue?(synagogue_id) = root? || (admin? && self.synagogue_id == synagogue_id)

  # Admins manage the users of their synagogue, except Root accounts.
  def manages_user?(other) = root? || (admin? && other.synagogue_id == synagogue_id && !other.root?)

  # Root may hand out any role; Admins may hand out every role but Root.
  def can_assign_user_type?(user_type_id) = root? || UserType.where(id: user_type_id, name: UserType::ROOT).none?

  # The password hash never leaves the server.
  def serializable_hash(options = nil)
    options = (options || {}).dup
    options[:except] = Array(options[:except]) + [ "password_digest" ]
    super(options)
  end
end
