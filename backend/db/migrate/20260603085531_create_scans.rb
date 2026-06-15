class CreateScans < ActiveRecord::Migration[8.0]
  def change
    create_table :scans, id: :uuid do |t|
      t.references :qr_code, null: false, foreign_key: true, type: :uuid
      t.datetime :scanned_at
      t.string :country
      t.string :city
      t.string :device_type
      t.string :os
      t.string :referrer

      t.timestamps
    end
  end
end
