class CreateScans < ActiveRecord::Migration[8.0]
  def change
    create_table :scans do |t|
      t.references :qr_code, null: false, foreign_key: true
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
