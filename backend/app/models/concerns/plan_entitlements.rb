# frozen_string_literal: true

# PlanEntitlements
# ================
# Single source of truth for what each plan tier allows.  The webhook handler
# (PaymentEventHandler, task #7) calls User#apply_plan_entitlements! after
# syncing `user.plan` from a Stripe subscription event so that limits stored on
# the user record (if any) stay consistent with the plan.
#
# Derived from the public pricing page:
#   /frontend/src/lib/config/plans.ts  +  /frontend/messages/en.json
#
# Limits key:
#   :dynamic_qr_codes   — max live dynamic QR codes (nil = unlimited)
#   :static_qr_codes    — max static QR codes (nil = unlimited)
#   :api_requests_month — API calls per month (nil = no API access)
#   :bulk_csv_batch     — max codes per CSV bulk-creation (nil = not available)
#   :landing_pages      — hosted landing pages (nil = unlimited)
#   :analytics          — :basic | :full
#   :custom_domain      — boolean
#   :white_label        — boolean (on request for business)
#   :exports            — array of allowed export formats
module PlanEntitlements
  extend ActiveSupport::Concern

  PLAN_LIMITS = {
    # Free — no Stripe product; limits enforced at creation time
    "free" => {
      dynamic_qr_codes:    2,
      static_qr_codes:     nil,   # unlimited
      api_requests_month:  nil,   # no API access
      bulk_csv_batch:      nil,   # not available
      landing_pages:       nil,   # unlimited
      analytics:           :basic,
      custom_domain:       false,
      white_label:         false,
      exports:             %w[png]
    },

    # Pro — 29 zł/mo (or annual with 20% off)
    "pro" => {
      dynamic_qr_codes:    25,
      static_qr_codes:     nil,
      api_requests_month:  1_000,
      bulk_csv_batch:      nil,   # not advertised on pro
      landing_pages:       nil,
      analytics:           :full,
      custom_domain:       false,
      white_label:         false,
      exports:             %w[png svg eps]
    },

    # Business — 79 zł/mo (or annual with 20% off)
    "business" => {
      dynamic_qr_codes:    nil,   # unlimited
      static_qr_codes:     nil,
      api_requests_month:  10_000,
      bulk_csv_batch:      500,
      landing_pages:       nil,
      analytics:           :full,
      custom_domain:       true,
      white_label:         true,  # on request
      exports:             %w[png svg eps]
    }
  }.freeze

  included do
    # Convenience accessor: limits hash for this user's current plan.
    def plan_limits
      PLAN_LIMITS.fetch(plan, PLAN_LIMITS["free"])
    end
  end

  # Class-level helper so controllers/services can check limits without a user
  # instance:  PlanEntitlements.limits_for("pro")
  def self.limits_for(plan_key)
    PLAN_LIMITS.fetch(plan_key.to_s, PLAN_LIMITS["free"])
  end
end
