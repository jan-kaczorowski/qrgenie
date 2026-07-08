class CreateWebhooks < ActiveRecord::Migration[8.0]
  def change
    create_table :webhooks, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :provider, null: false
      t.string :event_type, null: false
      t.string :stripe_event_id
      t.text :payload, null: false
      t.string :status, null: false, default: "pending"
      t.datetime :processed_at

      t.timestamps
    end

    add_index :webhooks, :stripe_event_id, unique: true
    add_index :webhooks, :status
    add_index :webhooks, :provider
  end
end
