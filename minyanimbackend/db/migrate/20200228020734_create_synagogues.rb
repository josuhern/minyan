class CreateSynagogues < ActiveRecord::Migration[5.2]
  enable_extension 'uuid-ossp'
enable_extension 'pgcrypto'
  def change
    create_table :synagogues, id: :uuid do |t|
      t.string :name
      t.string :address
      t.string :phone
      t.string :message

      t.timestamps
    end
  end
end
