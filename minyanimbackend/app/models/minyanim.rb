# One user's attendance answer for one pray (status 1 = will attend, 2 = if needed, 3 = not available).
class Minyanim < ApplicationRecord
  # The first key of the lock lock_answer takes, which keeps its locks apart from any other advisory
  # lock of the database.
  ANSWER_LOCK = 0x4d494e59 # "MINY"

  belongs_to :user
  belongs_to :pray

  before_validation :lock_user_and_pray

  STATUSES = [ 1, 2, 3 ].freeze

  # A status is checked as it was sent, so 1.5 is not taken for 1. A stored answer keeps whatever
  # status it has while no new one is given.
  validates :status, numericality: { only_integer: true }, if: :status_checked?
  validates :status, inclusion: { in: STATUSES }, if: -> { status_checked? && errors[:status].none? }

  # A member has one answer per pray, but the table has no unique index on user_id and pray_id (rows
  # written before the API kept one answer may repeat a pair). Two answers sent at the same moment
  # would both find none and both insert one. Whoever looks for the answer first takes this lock on
  # the pair until its transaction ends, so the second waits until the first has saved, and then
  # finds the answer and updates it. Call it inside a transaction.
  def self.lock_answer(user_id, pray_id)
    sql = sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?, hashtext(?))", ANSWER_LOCK, "#{user_id} #{pray_id}" ])
    with_connection { it.execute(sql) }
  end

  # Answers a deletion destroys (a member's, a service's, or those of all the members and services of
  # a user type or a synagogue) are locked all at once, by id, before it destroys any of them. Two
  # deletions that destroy some of the same answers then take them in the same order, and the second
  # waits for the first: destroyed one member or one service at a time, each in the order it found
  # them, each deletion would wait for an answer the other had destroyed, and the database would abort
  # one of them. Call it inside the transaction of the deletion, after the rows it deletes are locked.
  def self.lock_for_deletion(answers) = answers.order(:id).lock.pluck(:id)

  private
    def status_checked? = new_record? || status_came_from_user?

    # The minyanims table has no foreign keys. A member or a service deleted while an answer is written
    # to it would leave the answer behind: the deletion destroys the answers it finds, and then its row.
    # A new answer, and one given another member or service, holds a key-share lock on its member and
    # its service until its transaction ends (validation runs inside the transaction of the save); the
    # deletion first locks the row it deletes (User, Pray). Whichever locks first, the other waits. A
    # deletion that waited finds the answer and destroys it; an answer that waited finds the row gone,
    # and the association's validation answers "must exist". A record given as an object would be
    # trusted by that validation, so it is read again by its id. Members before services, as the
    # deletion of a synagogue destroys them.
    def lock_user_and_pray
      { user: User, pray: Pray }.each do |name, model|
        attribute = :"#{name}_id"
        next unless new_record? || will_save_change_to_attribute?(attribute)
        next if self[attribute].nil?

        locked = model.where(id: self[attribute]).lock("FOR KEY SHARE").pluck(:id)
        association(name).reset if locked.empty?
      end
    end
end
