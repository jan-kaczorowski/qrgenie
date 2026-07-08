class CreateProducts < ActiveRecord::Migration[8.0]
  def change
    create_table :products, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :name, null: false
      t.text :description
      t.string :plan_key, null: false   # free / pro / business
      t.string :interval, null: false   # month / year
      t.integer :amount_cents, null: false
      t.string :currency, null: false, default: "PLN"
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :products, :plan_key
    add_index :products, :active
    add_index :products, [ :plan_key, :interval ], unique: true
  end
end
