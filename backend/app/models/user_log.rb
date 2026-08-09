# frozen_string_literal: true

# UserLog
# =======
# Best-effort audit trail for meaningful account/billing transitions.
#
# Rows are written via UserLog.record(user, action, data), which is wrapped in a
# rescue so audit logging can NEVER break the calling flow (a Stripe webhook must
# still succeed even if the audit insert fails). On any error it logs and returns
# nil rather than raising.
class UserLog < ApplicationRecord
  belongs_to :user

  validates :action, presence: true

  # Record an audit entry. Best-effort: returns the created UserLog on success,
  # or nil on any failure (missing user, validation error, DB error). Never raises.
  #
  #   UserLog.record(user, "subscription.created", { plan: "pro", external_id: "sub_123" })
  def self.record(user, action, data = {})
    return nil if user.nil?

    create!(user: user, action: action, data: data || {})
  rescue StandardError => e
    Rails.logger.error("[UserLog] failed to record action=#{action} user=#{user&.id}: #{e.class}: #{e.message}")
    nil
  end
end
