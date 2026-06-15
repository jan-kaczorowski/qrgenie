class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users, id: :uuid do |t|
      t.string :email, null: false, default: ""
      t.string :encrypted_password, null: false, default: ""
      t.string :name
      t.string :plan, null: false, default: "free"

      t.timestamps
    end
    add_index :users, :email, unique: true
  end
end
