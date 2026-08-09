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
    when "subscription_schedule.updated", "customer.subscription_schedule.updated"
      handle_schedule_changed
    when "subscription_schedule.released", "customer.subscription_schedule.released",
         "subscription_schedule.canceled", "customer.subscription_schedule.canceled"
      handle_schedule_ended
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

    order = nil

    ActiveRecord::Base.transaction do
      order = find_or_create_order(user, product, event_data)

      # M2: populate billing_snapshot on first capture only.
      # The snapshot is a point-in-time record of buyer details and VAT
      # treatment at purchase time; it must never be overwritten by a webhook
      # replay (e.g. Stripe retries after transient failure) — the user may
      # have edited their billing profile between the original event and the
      # replay, and the invoice must reflect the original purchase data.
      if order && order.billing_snapshot.blank?
        order.update!(billing_snapshot: build_billing_snapshot(user, product, event_data))
      end

      if event_data["mode"] == "subscription" && event_data["subscription"].present?
        stripe_sub = Stripe::Subscription.retrieve(event_data["subscription"])
        upsert_subscription(user, normalise(stripe_sub), metadata)
      end
    end

    # M2: enqueue invoicing outside the transaction so a job-queue hiccup
    # doesn't roll back order creation.  Guard on WFIRMA_* presence so dev
    # environments without credentials don't attempt API calls.
    if order && wfirma_configured?
      InvoicingJob.perform_later(order.id)
      Rails.logger.info "[PaymentEventHandler] InvoicingJob enqueued for order=#{order.id}"
    end

    UserLog.record(user, "checkout.completed", {
      session_id:   event_data["id"],
      order_id:     order&.id,
      plan_key:     product&.plan_key,
      amount_cents: event_data["amount_total"].to_i,
      currency:     (event_data["currency"] || "pln").upcase
    })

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
    UserLog.record(subscription.user, "subscription.canceled", {
      external_id: subscription.external_id,
      plan_key:    subscription.product&.plan_key
    })
    recompute_user_plan(subscription.user)

    Rails.logger.info "[PaymentEventHandler] subscription.deleted — sub=#{event_data["id"]}, user=#{subscription.user_id}"
    { status: :ok, subscription_id: subscription.id }
  end

  # subscription_schedule.updated
  # -----------------------------
  # A Subscription Schedule was created/updated in Stripe. Re-derive the pending
  # downgrade target from the schedule's upcoming phase and sync it onto the
  # matching Subscription row.  Missing subscription is terminal (:ignored).
  def handle_schedule_changed
    subscription = subscription_for_schedule(event_data)
    unless subscription
      Rails.logger.warn "[PaymentEventHandler] Subscription not found for schedule #{event_data["id"]}"
      return { status: :ignored, error: "Subscription not found" }
    end

    sync_pending_plan_from_schedule(subscription, event_data)

    Rails.logger.info "[PaymentEventHandler] subscription_schedule.updated — schedule=#{event_data["id"]}, sub=#{subscription.external_id}"
    { status: :ok, subscription_id: subscription.id }
  end

  # subscription_schedule.released / .canceled
  # ------------------------------------------
  # The schedule was released (subscription keeps its current price) or canceled.
  # Either way there is no pending plan change anymore → clear it.
  def handle_schedule_ended
    subscription = subscription_for_schedule(event_data)
    unless subscription
      Rails.logger.warn "[PaymentEventHandler] Subscription not found for released/canceled schedule #{event_data["id"]}"
      return { status: :ignored, error: "Subscription not found" }
    end

    clear_pending_plan(subscription)

    Rails.logger.info "[PaymentEventHandler] #{event.type} — schedule=#{event_data["id"]}, sub=#{subscription.external_id}"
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

    # Codex #8: capture the invoice's payment_intent onto the subscription
    # Order so that a later charge.refunded event can locate the order by
    # stripe_payment_intent_id.  Subscription checkouts have a nil
    # payment_intent at the session level; the actual charge ID only arrives
    # here on the invoice event.
    payment_intent_id = event_data["payment_intent"]
    if payment_intent_id.present?
      order = subscription.user.orders
                          .where(stripe_payment_intent_id: nil)
                          .where(metadata: subscription.id) # fast path for the sub's order
                          .or(
                            subscription.user.orders
                              .where(stripe_payment_intent_id: nil)
                              .where("metadata->>'stripe_subscription_id' = ?", event_data["subscription"])
                          )
                          .first
      if order
        order.update_columns(stripe_payment_intent_id: payment_intent_id)
        Rails.logger.info "[PaymentEventHandler] Captured payment_intent #{payment_intent_id} onto order=#{order.id}"
      end
    end

    # Restore to active if Stripe healed a past_due subscription.
    if subscription.status == "past_due"
      subscription.update!(status: "active")
      recompute_user_plan(subscription.user)
    end

    UserLog.record(subscription.user, "invoice.paid", {
      invoice_id:      event_data["id"],
      subscription_id: event_data["subscription"],
      amount_paid:     event_data["amount_paid"],
      currency:        event_data["currency"]&.upcase
    })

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

    # amount_refunded is in the smallest currency unit (cents/grosze), same as
    # amount_cents — use directly.
    refunded_cents = event_data["amount_refunded"].to_i

    # Detect whether a correction invoice was already issued for a prior refund
    # on this order.  Stripe's amount_refunded is cumulative, so a second partial
    # refund arrives as a higher cumulative value on the same charge.
    #
    # Decision (product): issue exactly ONE automatic correction on the first
    # refund; flag subsequent refunds for manual accountant handling.
    # Full auto multi-correction is deferred pending wFirma sandbox verification
    # of the correction/parent_id linkage (already [VERIFY] in WfirmaService).
    already_corrected = order&.correction_invoice_id.present?
    prior_refunded    = order&.refunded_amount_cents.to_i

    if order
      order.update!(
        status:                "refunded",
        refunded_amount_cents: refunded_cents
      )
      UserLog.record(pa.user, "refund.processed", {
        order_id:              order.id,
        payment_intent:        payment_intent_id,
        refunded_amount_cents: refunded_cents
      })
      Rails.logger.info "[PaymentEventHandler] charge.refunded — order=#{order.id} refunded=#{refunded_cents}"
    else
      Rails.logger.warn "[PaymentEventHandler] charge.refunded — no order found for payment_intent=#{payment_intent_id}"
    end

    # M2: enqueue refund invoicing even if we couldn't find the order — the
    # job will back off gracefully when order_id is nil.  Guard on WFIRMA_*.
    #
    # Three cases when a correction is already on record:
    #   a) new cumulative > prior: second/partial refund — alert loudly for
    #      manual accountant handling; do NOT enqueue another job.
    #   b) new cumulative == prior: duplicate Stripe delivery — silent no-op;
    #      correction was already issued, nothing more to do.
    # When no correction has been issued yet, enqueue the job as normal.
    if already_corrected
      if refunded_cents > prior_refunded
        Rails.logger.error \
          "[MANUAL CORRECTION REQUIRED] order=#{order.id} already has " \
          "correction=#{order.correction_invoice_id} but refund increased " \
          "from #{prior_refunded} to #{refunded_cents} — " \
          "issue a correction invoice manually in wFirma"
      else
        Rails.logger.info \
          "[PaymentEventHandler] charge.refunded duplicate delivery — " \
          "correction already issued for order=#{order&.id}; skipping"
      end
    elsif wfirma_configured?
      RefundInvoicingJob.perform_later(order&.id, payment_intent_id)
      Rails.logger.info "[PaymentEventHandler] RefundInvoicingJob enqueued for order=#{order&.id}"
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

    sub          = user.subscriptions.find_or_initialize_by(external_id: sub_data["id"])
    is_new       = sub.new_record?
    was_cancel   = sub.cancel_at_period_end

    # Quantity from the first subscription item, defaulting to 1.
    items_data = sub_data.dig("items", "data")
    quantity   = items_data.is_a?(Array) ? (items_data.first&.dig("quantity") || 1) : 1

    cancel_at_period_end = sub_data["cancel_at_period_end"] || false

    sub.assign_attributes(
      product:              product,
      status:               sub_data["status"],
      current_period_start: timestamp(sub_data["current_period_start"]),
      current_period_end:   timestamp(sub_data["current_period_end"]) || Time.current + 30.days,
      cancel_at_period_end: cancel_at_period_end,
      quantity:             quantity
    )
    sub.save!

    # Sync the scheduled-downgrade-to-a-different-paid-plan state from any Stripe
    # Subscription Schedule attached to this subscription (see #sync_pending_plan).
    sync_pending_plan(sub, sub_data)

    # Audit the meaningful subscription transition.
    if is_new
      UserLog.record(user, "subscription.created", {
        external_id: sub.external_id,
        plan_key:    product&.plan_key,
        status:      sub.status
      })
    else
      UserLog.record(user, "subscription.updated", {
        external_id: sub.external_id,
        plan_key:    product&.plan_key,
        status:      sub.status
      })
    end

    # cancel-at-period-end just flipped on → downgrade-to-Free scheduled.
    if cancel_at_period_end && !was_cancel
      UserLog.record(user, "subscription.cancel_scheduled", {
        external_id: sub.external_id,
        plan_key:    product&.plan_key,
        effective_at: sub.current_period_end&.iso8601
      })
    end

    # past_due is a grace period — leave user.plan unchanged while Stripe retries.
    recompute_user_plan(user) unless sub_data["status"] == "past_due"

    sub
  end

  # ── Scheduled downgrade (Stripe Subscription Schedule) sync ──────────────────

  # Called from upsert_subscription on customer.subscription.created/.updated.
  #
  # If the Stripe subscription references a `schedule` id, retrieve the schedule
  # and derive the pending plan from its upcoming phase.  If there is no schedule
  # (or retrieval fails), clear any tracked pending plan — the schedule was
  # released/removed.
  def sync_pending_plan(subscription, sub_data)
    schedule_id = sub_data["schedule"]
    unless schedule_id.present?
      clear_pending_plan(subscription)
      return
    end

    schedule =
      begin
        normalise(Stripe::SubscriptionSchedule.retrieve(schedule_id))
      rescue Stripe::StripeError => e
        Rails.logger.warn "[PaymentEventHandler] SubscriptionSchedule.retrieve(#{schedule_id}) failed: #{e.message}"
        nil
      end

    unless schedule
      clear_pending_plan(subscription)
      return
    end

    sync_pending_plan_from_schedule(subscription, schedule, sub_data: sub_data)
  end

  # Given a normalised schedule Hash, find the upcoming phase, resolve its plan,
  # and set/clear pending_plan_key on the subscription accordingly.
  #
  # `sub_data` (optional) is the subscription payload used to source the current
  # period end when the phase boundary isn't otherwise available.
  def sync_pending_plan_from_schedule(subscription, schedule, sub_data: nil)
    # A released/canceled schedule carries no forward-looking phase.
    status = schedule["status"]
    if %w[released canceled].include?(status)
      clear_pending_plan(subscription)
      return
    end

    phase = upcoming_schedule_phase(schedule)
    unless phase
      clear_pending_plan(subscription)
      return
    end

    plan_key = plan_key_for_phase(phase)
    current_plan = subscription.product&.plan_key

    if plan_key.blank? || plan_key == current_plan
      clear_pending_plan(subscription)
      return
    end

    effective_at =
      timestamp(phase["start_date"]) ||
      timestamp(sub_data && sub_data["current_period_end"]) ||
      subscription.current_period_end

    set_pending_plan(subscription, plan_key, effective_at)
  end

  # The upcoming phase is the one that starts in the future (i.e. after the phase
  # currently in effect).  Stripe orders phases chronologically; we pick the
  # earliest phase whose start_date is strictly after "now".
  def upcoming_schedule_phase(schedule)
    phases = schedule["phases"]
    return nil unless phases.is_a?(Array)

    now = Time.current.to_i
    phases
      .select { |p| p["start_date"].to_i > now }
      .min_by { |p| p["start_date"].to_i }
  end

  # Resolve a schedule phase's plan_key.  Products in this app use dynamic Stripe
  # price_data (no stored Stripe Price IDs — see Product#to_stripe_line_item), so
  # the canonical resolution path is the phase item's metadata.product_id, mirroring
  # how upsert_subscription resolves the subscription's product.  As a fallback we
  # also honour a plan_key set directly in phase metadata.
  def plan_key_for_phase(phase)
    items = phase["items"]
    item  = items.is_a?(Array) ? items.first : nil

    product_id = item && (item.dig("metadata", "product_id") || item["metadata"]&.fetch("product_id", nil))
    product_id ||= phase.dig("metadata", "product_id")

    if product_id.present?
      product = Product.find_by(id: product_id)
      return product.plan_key if product
    end

    phase.dig("metadata", "plan_key").presence
  end

  # Persist the pending plan and audit it (only when it actually changes).
  def set_pending_plan(subscription, plan_key, effective_at)
    return if subscription.pending_plan_key == plan_key

    from_plan = subscription.product&.plan_key
    subscription.update!(pending_plan_key: plan_key, pending_plan_effective_at: effective_at)
    UserLog.record(subscription.user, "subscription.downgrade_scheduled", {
      external_id:  subscription.external_id,
      from_plan:    from_plan,
      to_plan:      plan_key,
      effective_at: effective_at&.iso8601
    })
  end

  # Clear any tracked pending plan and audit it (only when one was present).
  def clear_pending_plan(subscription)
    return if subscription.pending_plan_key.blank?

    cleared = subscription.pending_plan_key
    subscription.update!(pending_plan_key: nil, pending_plan_effective_at: nil)
    UserLog.record(subscription.user, "subscription.downgrade_canceled", {
      external_id: subscription.external_id,
      to_plan:     cleared
    })
  end

  # Locate the Subscription a schedule event refers to, via the schedule's
  # `subscription` id (matches Subscription#external_id).
  def subscription_for_schedule(schedule_data)
    external_id = schedule_data["subscription"]
    return nil unless external_id.present?
    Subscription.find_by(external_id: external_id)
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

    return if user.plan == new_plan

    old_plan = user.plan
    user.update!(plan: new_plan)
    UserLog.record(user, "plan.changed", { from: old_plan, to: new_plan })
  end

  # Build the point-in-time billing snapshot stored on the Order for wFirma
  # invoice generation.  Captures buyer details from both user fields and the
  # Stripe session's customer_details (in case the user hasn't saved their
  # billing profile yet), plus product line-item info and VAT treatment.
  #
  # The snapshot is intentionally frozen at order creation time — subsequent
  # edits to user billing fields don't affect already-issued invoices.
  def build_billing_snapshot(user, product, session_data)
    customer_details = session_data["customer_details"] || {}

    buyer = {
      "name"         => user.name,
      "email"        => user.email,
      "buyer_type"   => user.buyer_type,
      "company_name" => user.company_name,
      "nip"          => user.nip,
      "street"       => user.street.presence || customer_details.dig("address", "line1"),
      "city"         => user.city.presence    || customer_details.dig("address", "city"),
      "zip"          => user.zip.presence     || customer_details.dig("address", "postal_code"),
      # Countrycode intentionally PREFERS the Stripe-collected billing country
      # (checkout uses billing_address_collection: "required" so it is reliable
      # and reflects the actual buyer at purchase time).  The user profile field
      # is only used as a fallback for edge cases where Stripe omits the country.
      # This guards against the DB default "PL" masking non-PL buyers who never
      # updated their profile — wrong countrycode → wrong VAT treatment.
      "countrycode"  => customer_details.dig("address", "country").presence&.upcase ||
                        user.countrycode&.upcase
    }

    line_item = {
      "product_name" => product&.name,
      "plan_key"     => product&.plan_key,
      "interval"     => product&.interval,
      "amount_cents" => session_data["amount_total"].to_i,
      "currency"     => (session_data["currency"] || "pln").upcase
    }

    # Resolve VAT treatment now and embed it in the snapshot so InvoicingJob
    # doesn't need to call VIES again (and the audit record is immutable).
    # live_vies is gated on wfirma_configured? — with no wFirma creds (test/CI)
    # ViesService.check is never called, avoiding any network access to VIES.
    vat = VatTreatment.for(buyer, live_vies: wfirma_configured?)

    {
      "buyer"        => buyer,
      "line_item"    => line_item,
      "vat_treatment" => vat[:treatment].to_s,
      "vat_code"     => vat[:vat_code],
      "vat_annotation" => vat[:annotation],
      "vies_valid"   => vat[:vies_valid]
    }
  end

  # Guard: only enqueue invoicing jobs when ALL three wFirma credentials are
  # present.  This acts as the kill-switch — with any key absent (dev/test/
  # staging without real creds) no InvoicingJob or RefundInvoicingJob is ever
  # enqueued, so no live wFirma API call can happen.
  def wfirma_configured?
    ENV["WFIRMA_ACCESS_KEY"].present? &&
      ENV["WFIRMA_SECRET_KEY"].present? &&
      ENV["WFIRMA_APP_KEY"].present?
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
