class CreateIdentities < ActiveRecord::Migration[8.0]
  def change
    create_table :identities, id: :uuid do |t|
      # type: :uuid is required — the generator default only covers the PK, not FKs.
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string   :provider, null: false
      t.string   :uid,      null: false
      t.string   :email
      # We deliberately do NOT persist provider access/refresh tokens: nothing in the
      # app calls provider APIs, so storing them would be sensitive data at rest with no
      # use. Add them back (encrypted) if a provider-API feature is ever built.

      t.timestamps
    end

    # One identity per (provider, uid); a user holds at most one identity per provider.
    add_index :identities, [:provider, :uid], unique: true
    add_index :identities, [:user_id, :provider], unique: true
  end
end
