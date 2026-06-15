class CreateQrCodes < ActiveRecord::Migration[8.0]
  def change
    create_table :qr_codes, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.references :campaign, null: true, foreign_key: true, type: :uuid
      t.references :landing_page, null: true, foreign_key: { to_table: :landing_pages }, type: :uuid
      t.string :name
      t.string :qr_type
      t.string :mode
      t.string :status, null: false, default: "active"
      t.string :slug, null: false
      t.string :destination
      t.integer :scan_count, null: false, default: 0
      t.datetime :last_scan_at
      t.boolean :redirect_locked, null: false, default: false
      t.json :content
      t.json :design

      t.timestamps
    end
    add_index :qr_codes, :slug, unique: true
    add_index :qr_codes, :qr_type
    add_index :qr_codes, :mode
    add_index :qr_codes, :status
  end
end
