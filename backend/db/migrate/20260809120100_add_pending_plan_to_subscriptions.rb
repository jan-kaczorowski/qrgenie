# frozen_string_literal: true

class AddPendingPlanToSubscriptions < ActiveRecord::Migration[8.0]
  def change
    add_column :subscriptions, :pending_plan_key, :string
    add_column :subscriptions, :pending_plan_effective_at, :datetime
  end
end
