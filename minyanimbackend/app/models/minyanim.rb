# One user's attendance answer for one pray (status 1 = will attend, 2 = if needed, 3 = not available).
class Minyanim < ApplicationRecord
  # The first key of the lock lock_answer takes, which keeps its locks apart from any other advisory
  # lock of the database.
  ANSWER_LOCK = 0x4d494e59 # "MINY"

  belongs_to :user
  belongs_to :pray

  # A member has one answer per pray, but the table has no unique index on user_id and pray_id (rows
  # written before the API kept one answer may repeat a pair). Two answers sent at the same moment
  # would both find none and both insert one. Whoever looks for the answer first takes this lock on
  # the pair until its transaction ends, so the second waits until the first has saved, and then
  # finds the answer and updates it. Call it inside a transaction.
  def self.lock_answer(user_id, pray_id)
    sql = sanitize_sql_array([ "SELECT pg_advisory_xact_lock(?, hashtext(?))", ANSWER_LOCK, "#{user_id} #{pray_id}" ])
    with_connection { it.execute(sql) }
  end
end
