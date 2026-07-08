class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.references :product, null: false, foreign_key: true, type: :uuid
      t.integer :amount_cents, null: false
      t.string :currency, null: false, default: "PLN"
      t.string :order_type, null: false   # one_time / top_up / subscription
      t.string :status, null: false, default: "pending"   # pending / succeeded / failed / refunded
      t.string :stripe_payment_intent_id
      t.jsonb :metadata, null: false, default: {}
      # Milestone 2: wFirma invoice fields will be added here

      t.timestamps
    end

    add_index :orders, :status
    add_index :orders, :stripe_payment_intent_id
    add_index :orders, [ :user_id, :status ]
  end
end
