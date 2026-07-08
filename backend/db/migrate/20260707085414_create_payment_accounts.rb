class CreatePaymentAccounts < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_accounts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :provider, null: false, default: "stripe"
      t.string :external_customer_id
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :payment_accounts, [ :user_id, :provider ], unique: true
  end
end
