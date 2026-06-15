class CreateRedirectHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :redirect_histories, id: :uuid do |t|
      t.references :qr_code, null: false, foreign_key: true, type: :uuid
      t.string :from_value
      t.string :to_value

      t.timestamps
    end
  end
end
