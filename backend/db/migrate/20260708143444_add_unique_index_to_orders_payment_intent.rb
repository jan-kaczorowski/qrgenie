class AddUniqueIndexToOrdersPaymentIntent < ActiveRecord::Migration[8.0]
  def change
    # Replace the plain index on stripe_payment_intent_id with a partial
    # UNIQUE index. Subscription orders have nil payment_intent_id (the
    # reliable idempotency key for those is stripe_checkout_session_id, which
    # already has its own partial unique index). The WHERE NOT NULL partial
    # form avoids a false uniqueness collision on rows where the column is nil.
    remove_index :orders, name: "index_orders_on_stripe_payment_intent_id"

    add_index :orders, :stripe_payment_intent_id,
              unique: true,
              where: "stripe_payment_intent_id IS NOT NULL",
              name:  "index_orders_on_stripe_payment_intent_id"
  end
end
