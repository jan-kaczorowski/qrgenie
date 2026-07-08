class CreateSubscriptions < ActiveRecord::Migration[8.0]
  def change
    create_table :subscriptions, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.references :product, null: true, foreign_key: true, type: :uuid
      t.string :external_id, null: false   # Stripe subscription id
      t.string :status, null: false
      t.datetime :current_period_start
      t.datetime :current_period_end
      t.boolean :cancel_at_period_end, null: false, default: false
      t.integer :quantity, null: false, default: 1

      t.timestamps
    end

    add_index :subscriptions, :external_id, unique: true
    add_index :subscriptions, :status
  end
end
