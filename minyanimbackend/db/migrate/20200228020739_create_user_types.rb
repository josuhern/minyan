class CreateUserTypes < ActiveRecord::Migration[5.2]
  def change
    create_table :user_types, id: :uuid do |t|
      t.string :name
      t.index :name, unique: true

      t.timestamps
    end
  end
end
