# frozen_string_literal: true

class CreateUserLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :user_logs, id: :uuid do |t|
      t.references :user, type: :uuid, null: false, foreign_key: true
      t.string :action, null: false
      t.jsonb :data, default: {}, null: false

      t.timestamps
    end

    add_index :user_logs, [ :user_id, :created_at ]
    add_index :user_logs, :action
  end
end
