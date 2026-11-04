class CreateUsers < ActiveRecord::Migration[5.2]
  def change
    create_table :users, id: :uuid do |t|
      t.belongs_to :user_type, type: :uuid, index: true
      t.belongs_to :synagogue, type: :uuid, index: true
      t.string :name
      t.string :lastname
      t.string :email
      t.string :phone
      t.string :address
      t.string :password_digest
      t.boolean :active
      t.index :email, unique: true

      t.timestamps
    end
  end
end
