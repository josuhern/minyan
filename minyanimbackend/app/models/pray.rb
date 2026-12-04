class Pray < ApplicationRecord
  belongs_to :synagogue
  has_many :minyanims, dependent: :destroy

  before_validation :lock_synagogue

  # Locked before the answers are destroyed: an answer written to it at the same moment waits, or is
  # waited for and destroyed with the others (Minyanim#lock_user_and_pray). A service already deleted
  # by another request has nothing to lock, and its deletion goes on as before. Its answers are locked
  # next (Minyanim.lock_for_deletion).
  before_destroy -> { self.class.where(id: id).lock.pluck(:id); Minyanim.lock_for_deletion(minyanims) }, prepend: true

  private
    # The prays table has no foreign keys. A synagogue deleted while a service is written into it or
    # out of it would leave the service without one, or lose it: the deletion destroys the services it
    # finds, and then its row. A new service, and one moved to another synagogue, holds a key-share lock
    # on that synagogue, and on the one it leaves, until its transaction ends (validation runs inside
    # the transaction of the save); the deletion first locks the row it deletes (Synagogue). Whichever
    # locks first, the other waits. A deletion that waited finds the service where the write put it: it
    # destroys a service written into it, and not one moved out. A write that waited finds the
    # synagogue gone: written into it, the association's validation answers "must exist"; moved out of
    # it, the service was destroyed with it, and the write raises RecordNotFound. A record given as an
    # object would be trusted by that validation, so it is read again by its id. Synagogues by id, as
    # User#lock_synagogue_and_user_type takes them.
    def lock_synagogue
      return unless new_record? || will_save_change_to_synagogue_id?

      left = synagogue_id_in_database if persisted?
      Synagogue.where(id: [ synagogue_id, left ].compact).order(:id).lock("FOR KEY SHARE").pluck(:id)
      association(:synagogue).reset unless synagogue_id.nil? || Synagogue.exists?(synagogue_id)
      raise ActiveRecord::RecordNotFound.new("Pray not found", self.class.name, :id, id) if !left.nil? && !self.class.exists?(id)
    end
end
