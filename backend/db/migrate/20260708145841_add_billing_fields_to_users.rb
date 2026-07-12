class AddBillingFieldsToUsers < ActiveRecord::Migration[8.0]
  def change
    # Billing address + tax identity for wFirma invoice generation (M2).
    # buyer_type distinguishes B2C ("person") from B2B ("company") flows.
    # Company buyers require company_name + nip; person buyers need only name.
    add_column :users, :buyer_type,    :string, default: "person"
    add_column :users, :company_name,  :string
    add_column :users, :nip,           :string   # Polish tax id (10 digits)
    add_column :users, :street,        :string
    add_column :users, :city,          :string
    add_column :users, :zip,           :string
    add_column :users, :countrycode,   :string, default: "PL"

    add_index :users, :buyer_type
  end
end
