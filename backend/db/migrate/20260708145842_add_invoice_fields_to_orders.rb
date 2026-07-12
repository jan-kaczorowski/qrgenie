class AddInvoiceFieldsToOrders < ActiveRecord::Migration[8.0]
  def change
    # wFirma invoice tracking fields for M2. Left room for these in the
    # original create_orders migration comment; adding them now.
    add_column :orders, :invoice_id,                 :string   # wFirma invoice id
    add_column :orders, :accounting_svc_company_id,  :string   # wFirma company id at issuance
    add_column :orders, :correction_invoice_id,      :string   # wFirma correction/credit note id
    add_column :orders, :refunded_amount_cents,       :integer, default: 0
    add_column :orders, :billing_snapshot,           :jsonb,   default: {}

    add_index :orders, :invoice_id
    add_index :orders, :correction_invoice_id
  end
end
