class CreatePrays < ActiveRecord::Migration[5.2]
  def change
    create_table :prays, id: :uuid do |t|
      t.belongs_to :synagogue, type: :uuid, index: true
      t.string :name
      t.string :description
      t.boolean :special
      t.datetime :date

      t.timestamps
    end
  end
end
