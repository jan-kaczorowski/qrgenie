class AddUniqueIndexToPaymentAccountsCustomer < ActiveRecord::Migration[8.0]
  def change
    # Prevents duplicate Stripe customers per provider — pairs with the
    # with_lock guard in PaymentService#find_or_create_payment_account.
    # external_customer_id is nullable (account may exist before Stripe
    # customer is created), so the index uses WHERE to exclude nulls and
    # avoid a false uniqueness collision on un-provisioned rows.
    add_index :payment_accounts, [ :provider, :external_customer_id ],
              unique: true,
              where: "external_customer_id IS NOT NULL",
              name: "index_payment_accounts_on_provider_and_external_customer_id"
  end
end
