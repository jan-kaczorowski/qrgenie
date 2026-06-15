class CreateLandingPages < ActiveRecord::Migration[8.0]
  def change
    create_table :landing_pages, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :slug, null: false
      t.string :template
      t.string :title
      t.json :data
      t.boolean :published, null: false, default: false

      t.timestamps
    end
    add_index :landing_pages, :slug, unique: true
  end
end
