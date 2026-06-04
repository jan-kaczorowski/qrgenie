class CreateRedirectHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :redirect_histories do |t|
      t.references :qr_code, null: false, foreign_key: true
      t.string :from_value
      t.string :to_value

      t.timestamps
    end
  end
end
