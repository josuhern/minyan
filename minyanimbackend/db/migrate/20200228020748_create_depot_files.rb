class CreateDepotFiles < ActiveRecord::Migration[5.2]
  def change
    create_table :depot_files, id: :uuid do |t|
      t.uuid :owner_id
      t.string :path_file
      t.string :file_name

      t.timestamps
    end
  end
end
