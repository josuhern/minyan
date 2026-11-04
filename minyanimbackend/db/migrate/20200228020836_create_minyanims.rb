class CreateMinyanims < ActiveRecord::Migration[5.2]
  def change
    create_table :minyanims, id: :uuid do |t|
      t.belongs_to :user, type: :uuid, index: true
      t.belongs_to :pray, type: :uuid, index: true
      t.integer :status

      t.timestamps
    end
  end
end
