# frozen_string_literal: true

# PaymentEventHandler
# ===================
# Processes verified Stripe webhook events.  Called by the webhook controller:
#
#   PaymentEventHandler.new(event).handle
#
# Return protocol — every handler returns one of:
#   { status: :ok,      ... }   — processed successfully; webhook marked done
#   { status: :ignored, ... }   — not ours or terminal not-found; ack to Stripe
#   { status: :retry,   ... }   — transient dependency missing; webhook marked
#                                 failed so Stripe retries (e.g. PaymentAccount
#                                 not yet written when subscription event arrives)
#
# Stripe event data is normalised to a plain Hash with string keys via
# `as_json` (recurses fully through nested Stripe::StripeObject fields).
#
# Plan sync contract (recomputed from all remaining active/trialing
# subscriptions after every status change):
#   Any active/trialing sub exists → highest tier among them (business > pro)
#   past_due status               → grace: leave user.plan unchanged
#   No active/trialing sub left   → "free"
#
# Metadata set by PaymentService on both the Checkout Session and
# subscription_data:
#   session:           { user_id:, product_id:, plan_key:, interval: }
#   subscription_data: { user_id:, product_id: }
class PaymentEventHandler
  # Tier rank for plan recompute: higher index = higher tier.
  PLAN_TIER = { "free" => 0, "pro" => 1, "business" => 2 }.freeze

  attr_reader :event, :event_data

  def initialize(event)
    @event = event
    @event_data = normalise(event.data.object)
  end

  # Route to the correct handler based on event type.  Unknown types are
  # acknowledged (:ignored) — the webhook controller marks them processed.
  def handle
    case event.type
    when "checkout.session.completed"
      handle_checkout_completed
    when "customer.subscription.created", "customer.subscription.updated"
      handle_subscription_upsert
    when "customer.subscription.deleted"
      handle_subscription_deleted
    when "invoice.payment_succeeded"
      handle_invoice_payment_succeeded
    when "invoice.payment_failed"
      handle_invoice_payment_failed
    when "charge.refunded"
      handle_charge_refunded
    else
      Rails.logger.info "[PaymentEventHandler] Unhandled event type: #{event.type}"
      { status: :ignored, message: "Event type not handled" }
    end
  end

  private

  # ── Event handlers ──────────────────────────────────────────────────────────

  # checkout.session.completed
  # --------------------------
  # 1. Resolve the user (PaymentAccount by customer_id, fallback to
  #    metadata.user_id).
  # 2. Create the initial Order (idempotent on payment_intent_id).
  # 3. Retrieve + upsert the Subscription from Stripe.
  # 4. Recompute user.plan from all active/trialing subscriptions.
  def handle_checkout_completed
    user = resolve_user_from_checkout(event_data)
    unless user
      Rails.logger.error "[PaymentEventHandler] User not found for checkout session #{event_data["id"]}"
      return { status: :ignored, error: "User not found" }
    end

    metadata = event_data["metadata"] || {}
    product  = Product.find_by(id: metadata["product_id"])

    ActiveRecord::Base.transaction do
      find_or_create_order(user, product, event_data)

      if event_data["mode"] == "subscription" && event_data["subscription"].present?
        stripe_sub = Stripe::Subscription.retrieve(event_data["subscription"])
        upsert_subscription(user, normalise(stripe_sub), metadata)
      end
    end

    Rails.logger.info "[PaymentEventHandler] checkout.session.completed — user=#{user.id}"
    { status: :ok, user_id: user.id }
  end

  # customer.subscription.created / customer.subscription.updated
  # -------------------------------------------------------------
  # Upsert the Subscription row and recompute user.plan.
  #
  # Missing PaymentAccount here is transient: the checkout.session.completed
  # event (which creates the PaymentAccount) may not have been processed yet.
  # Return :retry so the webhook controller marks it failed and Stripe retries.
  def handle_subscription_upsert
    pa = find_payment_account(event_data["customer"])
    unless pa
      Rails.logger.warn "[PaymentEventHandler] PaymentAccount not found for customer #{event_data["customer"]} — scheduling retry"
      return { status: :retry, error: "PaymentAccount not found" }
    end

    metadata = event_data["metadata"] || {}
    upsert_subscription(pa.user, event_data, metadata)

    Rails.logger.info "[PaymentEventHandler] #{event.type} — sub=#{event_data["id"]}"
    { status: :ok, subscription_external_id: event_data["id"] }
  end

  # customer.subscription.deleted
  # ------------------------------
  # Mark the subscription canceled, then recompute plan from remaining
  # active/trialing subscriptions (a user may have more than one).
  # Missing sub is terminal (:ignored) — already gone, nothing to do.
  def handle_subscription_deleted
    subscription = Subscription.find_by(external_id: event_data["id"])
    unless subscription
      Rails.logger.warn "[PaymentEventHandler] Subscription not found for deleted event: #{event_data["id"]}"
      return { status: :ignored, error: "Subscription not found" }
    end

    subscription.update!(status: "canceled")
    recompute_user_plan(subscription.user)

    Rails.logger.info "[PaymentEventHandler] subscription.deleted — sub=#{event_data["id"]}, user=#{subscription.user_id}"
    { status: :ok, subscription_id: subscription.id }
  end

  # invoice.payment_succeeded
  # -------------------------
  # Restore a past_due subscription to active and recompute plan.
  # (Per-renewal Order creation is a Milestone 2 concern once wFirma invoicing
  # lands — the initial Order is already created in checkout.session.completed.)
  def handle_invoice_payment_succeeded
    return { status: :ignored, message: "No subscription on invoice" } unless event_data["subscription"].present?

    subscription = Subscription.find_by(external_id: event_data["subscription"])
    unless subscription
      Rails.logger.warn "[PaymentEventHandler] Subscription not found: #{event_data["subscription"]}"
      return { status: :ignored, error: "Subscription not found" }
    end

    # Restore to active if Stripe healed a past_due subscription.
    if subscription.status == "past_due"
      subscription.update!(status: "active")
      recompute_user_plan(subscription.user)
    end

    Rails.logger.info "[PaymentEventHandler] invoice.payment_succeeded — sub=#{event_data["subscription"]}"
    { status: :ok, subscription_id: subscription.id }
  end

  # invoice.payment_failed
  # ----------------------
  # Mark the subscription past_due.  Plan is NOT changed — past_due is a grace
  # period: the user keeps their current plan while Stripe retries the charge.
  # No retry job at this milestone (no mailers/jobs in scope).
  def handle_invoice_payment_failed
    return { status: :ignored, message: "No subscription on invoice" } unless event_data["subscription"].present?

    subscription = Subscription.find_by(external_id: event_data["subscription"])
    unless subscription
      Rails.logger.warn "[PaymentEventHandler] Subscription not found: #{event_data["subscription"]}"
      return { status: :ignored, error: "Subscription not found" }
    end

    subscription.update!(status: "past_due")
    # Intentionally no plan sync — past_due is grace, user.plan stays as-is.

    Rails.logger.warn "[PaymentEventHandler] invoice.payment_failed — sub=#{event_data["subscription"]}, user=#{subscription.user_id}"
    { status: :ok, subscription_id: subscription.id }
  end

  # charge.refunded
  # ---------------
  # Locate the Order by payment_intent and mark it refunded.
  # No order found is :ignored — could be a non-subscription charge we don't
  # track.  wFirma correction invoice is a Milestone 2 concern.
  def handle_charge_refunded
    pa = find_payment_account(event_data["customer"])
    unless pa
      Rails.logger.warn "[PaymentEventHandler] PaymentAccount not found for customer #{event_data["customer"]}"
      return { status: :ignored, error: "PaymentAccount not found" }
    end

    payment_intent_id = event_data["payment_intent"] || event_data["id"]
    order = pa.user.orders.find_by(stripe_payment_intent_id: payment_intent_id)

    if order
      order.update!(status: "refunded")
      Rails.logger.info "[PaymentEventHandler] charge.refunded — order=#{order.id}"
    else
      Rails.logger.warn "[PaymentEventHandler] charge.refunded — no order found for payment_intent=#{payment_intent_id}"
    end

    { status: :ok, order_id: order&.id }
  end

  # ── Helpers ─────────────────────────────────────────────────────────────────

  # Find the PaymentAccount by Stripe customer_id.  No auto-create here; the
  # account is always provisioned by PaymentService.create_checkout_session
  # before a session completes.
  def find_payment_account(customer_id)
    return nil unless customer_id.present?
    PaymentAccount.find_by(provider: "stripe", external_customer_id: customer_id)
  end

  # For checkout.session.completed we first try the PaymentAccount (already
  # exists for returning users), then fall back to metadata.user_id (covers
  # first-time checkout where the PaymentAccount may have just been written).
  def resolve_user_from_checkout(session_data)
    pa = find_payment_account(session_data["customer"])
    return pa.user if pa

    user_id = session_data.dig("metadata", "user_id")
    User.find_by(id: user_id)
  end

  # Idempotent order creation — PG-safe under concurrency.
  #
  # Problem: find_or_create_order is called inside the handler's outer
  # ActiveRecord::Base.transaction (see handle_checkout_completed).  On
  # PostgreSQL a bare RecordNotUnique aborts that transaction, so any rescue
  # that tries to re-fetch the existing row immediately hits "PG::InFailedSqlTransaction:
  # current transaction is aborted".
  #
  # Fix: use `create_or_find_by` (Rails 6+), which internally wraps the INSERT
  # in a SAVEPOINT, rescues RecordNotUnique, rolls back only the savepoint, and
  # re-finds the existing row — all while leaving the outer transaction alive.
  # The pre-INSERT find (fast path) avoids the savepoint overhead on replays.
  def find_or_create_order(user, product, session_data)
    return unless product

    payment_intent_id   = session_data["payment_intent"]
    checkout_session_id = session_data["id"]

    # Fast path: check indexed columns before touching the write path.
    # Avoids savepoint overhead on the common replay case.
    existing = user.orders.find_by(stripe_payment_intent_id: payment_intent_id) if payment_intent_id.present?
    existing ||= user.orders.find_by(stripe_checkout_session_id: checkout_session_id)
    return existing if existing

    # create_or_find_by uses a SAVEPOINT internally so a concurrent duplicate
    # INSERT rolls back only the savepoint and the outer transaction stays alive.
    # We look up by stripe_checkout_session_id (the more reliable key — present
    # even on free-trial checkouts where payment_intent is nil).
    order = user.orders.create_or_find_by(stripe_checkout_session_id: checkout_session_id) do |o|
      o.product                    = product
      o.amount_cents               = session_data["amount_total"].to_i
      o.currency                   = (session_data["currency"] || "pln").upcase
      o.order_type                 = "subscription"
      o.status                     = "succeeded"
      o.stripe_payment_intent_id   = payment_intent_id
      o.metadata                   = { stripe_subscription_id: session_data["subscription"] }
    end

    Rails.logger.info "[PaymentEventHandler] Order #{order.id} (#{order.previously_new_record? ? "created" : "found existing"}) for session=#{checkout_session_id}"
    order
  end

  # Find-or-initialize the Subscription row, populate all available columns,
  # save, then recompute user.plan from all remaining active/trialing subs.
  #
  # sub_data  — normalised Hash of the Stripe Subscription object
  # metadata  — Hash with at least "product_id" (from PaymentService)
  def upsert_subscription(user, sub_data, metadata = {})
    product_id = metadata["product_id"] || sub_data.dig("metadata", "product_id")
    product    = Product.find_by(id: product_id)

    sub = user.subscriptions.find_or_initialize_by(external_id: sub_data["id"])

    # Quantity from the first subscription item, defaulting to 1.
    items_data = sub_data.dig("items", "data")
    quantity   = items_data.is_a?(Array) ? (items_data.first&.dig("quantity") || 1) : 1

    sub.assign_attributes(
      product:              product,
      status:               sub_data["status"],
      current_period_start: timestamp(sub_data["current_period_start"]),
      current_period_end:   timestamp(sub_data["current_period_end"]) || Time.current + 30.days,
      cancel_at_period_end: sub_data["cancel_at_period_end"] || false,
      quantity:             quantity
    )
    sub.save!

    # past_due is a grace period — leave user.plan unchanged while Stripe retries.
    recompute_user_plan(user) unless sub_data["status"] == "past_due"

    sub
  end

  # Recompute user.plan from the user's current active/trialing subscriptions.
  # Takes the highest tier found (business > pro > free); falls back to "free"
  # when no active/trialing subscriptions remain (e.g. after cancellation).
  #
  # This is safer than the previous single-event approach, which would
  # incorrectly downgrade a user who still held a second active subscription.
  def recompute_user_plan(user)
    active_plan_keys = user.subscriptions
                           .active  # scope: status IN ('active','trialing')
                           .joins(:product)
                           .pluck("products.plan_key")

    new_plan = active_plan_keys.max_by { |k| PLAN_TIER.fetch(k, 0) } || "free"

    user.update!(plan: new_plan) unless user.plan == new_plan
  end

  # Normalise a Stripe::StripeObject (or Hash) to a plain Ruby Hash with string
  # keys so all downstream code can use plain [] / dig without worrying about
  # object type.  `as_json` recurses fully through nested StripeObjects;
  # `to_h` is shallow and leaves nested fields as StripeObjects (no #dig).
  def normalise(obj)
    return obj if obj.is_a?(Hash)
    obj.as_json
  end

  # Convert a Unix timestamp integer to a Time, returning nil if blank.
  def timestamp(unix_int)
    return nil unless unix_int.present?
    Time.at(unix_int.to_i)
  end
end
