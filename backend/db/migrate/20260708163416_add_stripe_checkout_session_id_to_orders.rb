class AddStripeCheckoutSessionIdToOrders < ActiveRecord::Migration[8.0]
  def change
    add_column :orders, :stripe_checkout_session_id, :string

    # Unique index provides the DB-level idempotency backstop: a concurrent
    # duplicate checkout.session.completed delivery will hit a
    # RecordNotUnique on insert rather than creating a second Order row.
    # Partial index (WHERE NOT NULL) keeps it lean — most orders will have
    # a session id, but we don't want to index NULLs against each other.
    add_index :orders, :stripe_checkout_session_id,
              unique: true,
              where: "stripe_checkout_session_id IS NOT NULL",
              name: "index_orders_on_stripe_checkout_session_id"
  end
end
