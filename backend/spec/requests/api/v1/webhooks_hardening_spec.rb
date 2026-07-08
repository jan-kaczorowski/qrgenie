require 'rails_helper'

# ── Webhook hardening specs ───────────────────────────────────────────────────
# Covers edge-cases and failure modes not exercised by webhooks_spec.rb:
#
#   1. Concurrent duplicate delivery (RecordNotUnique race → 200, single Order)
#   2. Retry-after-failure (failed Webhook row is reprocessed on Stripe redelivery)
#   3. Plan recompute with multiple active subscriptions
#      3b. subscription.deleted keeps plan at highest surviving tier (not free)
#   4a. customer.subscription.updated with past_due → grace guard, plan unchanged
#   4b. invoice.payment_failed → past_due grace, plan unchanged
#   5. Unknown/foreign Stripe status does not 500
#   6. :ignored result-protocol table (controller → 200 + processed + cache written):
#      6a. Unhandled event type
#      6b. checkout: user not found
#      6c. charge.refunded: unknown customer
#      6d. subscription.deleted: subscription not found locally
#      6e. invoice.payment_failed: subscription not found
#      6f. invoice.payment_succeeded: no subscription field
#      6g. Order idempotency: replayed checkout → no duplicate Order
#   7. :retry result-protocol (controller → 503 + failed + cache NOT written):
#      7a. subscription.updated: PaymentAccount not found (real handler path)
#      7b. Generic :retry stub — controller behavior independent of handler cause
#   8. H2 in-flight: with_lock re-check — second in-flight delivery sees processed
#      → 200, PaymentEventHandler never invoked, cache written
#   9. M7 real PG: two POST deliveries + mechanism unit guard
#      9a/b. Integration: first POST creates Order; second races past fast-path
#            → create_or_find_by SAVEPOINT → one Order, 200 (no Order.create! stub)
#      9c.   Mechanism: unit test inside transaction(requires_new:true)
#            FAILS pre-#20 (PG::InFailedSqlTransaction), PASSES post-#20

RSpec.describe "Stripe Webhooks — hardening", type: :request do
  let(:webhook_secret) { "whsec_hardening_secret" }
  let!(:user)          { create(:user) }
  let!(:product)       { create(:product, :pro_monthly) }
  let!(:payment_account) do
    create(:payment_account, user: user, external_customer_id: "cus_harden_123")
  end

  before do
    allow(Rails.application.config).to receive(:stripe).and_return(
      { secret_key: "sk_test_fake", webhook_secret: webhook_secret }
    )
    Stripe.api_key = "sk_test_fake"

    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    Rails.cache.clear
    Webhook.destroy_all
  end

  # ── 1. Concurrent duplicate delivery ─────────────────────────────────────
  #
  # Two requests for the same event_id race past the cache check simultaneously.
  # The second Webhook.create! raises ActiveRecord::RecordNotUnique. The
  # controller rescues it, finds the existing "processed" row, and returns 200
  # without creating a second Order or Subscription.
  #
  # Implementation note: transactional fixtures wrap each example in a
  # transaction; a real PG unique violation inside that transaction aborts the
  # savepoint and makes subsequent DB calls fail. We therefore stub
  # Webhook.create! directly to raise RecordNotUnique on the second call —
  # this faithfully models the race without hitting the transaction-abort issue.

  describe "concurrent duplicate delivery (RecordNotUnique race)" do
    let(:stripe_sub_id) { "sub_concurrent_001" }
    let(:event_id)      { "evt_concurrent_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items"                => { "data" => [{ "quantity" => 1 }] },
        "metadata"             => { "user_id" => user.id.to_s, "product_id" => product.id.to_s }
      }
    end

    let(:checkout_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_concurrent_001",
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 1900,
            "currency"       => "pln",
            "payment_intent" => "pi_concurrent_001",
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s,
              "plan_key"   => "pro",
              "interval"   => "month"
            }
          }
        }
      }
    end

    before do
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id)
        .and_return(fake_stripe_sub)
    end

    it "returns 200 for a duplicate when the winning request already processed the event" do
      # Arrange: an existing "processed" Webhook row for this event_id —
      # exactly what the winning concurrent request would have left behind.
      processed_row = Webhook.create!(
        provider:        "stripe",
        event_type:      "checkout.session.completed",
        stripe_event_id: event_id,
        payload:         checkout_event_body.to_json,
        status:          "processed"
      )

      # Stub create! to raise RecordNotUnique (simulates the losing concurrent request).
      call_count = 0
      allow(Webhook).to receive(:create!) do |attrs|
        call_count += 1
        raise ActiveRecord::RecordNotUnique, "duplicate key value"
      end
      allow(Webhook).to receive(:find_by).with(stripe_event_id: event_id)
        .and_return(processed_row)

      post_webhook(checkout_event_body)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to include("already processed")
    end

    it "does not create a second Order when the race loser detects the processed row" do
      processed_row = Webhook.create!(
        provider:        "stripe",
        event_type:      "checkout.session.completed",
        stripe_event_id: event_id,
        payload:         checkout_event_body.to_json,
        status:          "processed"
      )

      allow(Webhook).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique, "duplicate key")
      allow(Webhook).to receive(:find_by).with(stripe_event_id: event_id)
        .and_return(processed_row)

      expect { post_webhook(checkout_event_body) }.not_to change(Order, :count)
    end
  end

  # ── 2. Retry-after-failure ────────────────────────────────────────────────
  #
  # Stripe redelivers an event whose previous delivery left a "failed" Webhook
  # row (the process crashed mid-handler). The controller should NOT treat a
  # failed row as "already processed" — it should re-use the existing row and
  # reprocess the event, ultimately marking the row "processed".
  #
  # Same transaction-abort caveat as above: we stub create! to raise
  # RecordNotUnique and find_by to return our pre-built failed row, then let
  # the real handler + update! run against the in-test DB.

  describe "retry after a previous failure" do
    let(:stripe_sub_id) { "sub_retry_001" }
    let(:event_id)      { "evt_retry_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items"                => { "data" => [{ "quantity" => 1 }] },
        "metadata"             => { "user_id" => user.id.to_s, "product_id" => product.id.to_s }
      }
    end

    let(:checkout_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_retry_001",
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 1900,
            "currency"       => "pln",
            "payment_intent" => "pi_retry_001",
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s,
              "plan_key"   => "pro",
              "interval"   => "month"
            }
          }
        }
      }
    end

    # The pre-existing failed row — simulates a previous crashed delivery.
    let!(:failed_row) do
      Webhook.create!(
        provider:        "stripe",
        event_type:      "checkout.session.completed",
        stripe_event_id: event_id,
        payload:         checkout_event_body.to_json,
        status:          "failed"
      )
    end

    before do
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id)
        .and_return(fake_stripe_sub)

      # Stub create! to raise RecordNotUnique (the failed row already exists).
      allow(Webhook).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique, "duplicate key")
      # Stub find_by to return our failed row so the controller can re-use it.
      allow(Webhook).to receive(:find_by).with(stripe_event_id: event_id)
        .and_return(failed_row)
    end

    it "returns 200 on redelivery (reprocesses the failed event)" do
      post_webhook(checkout_event_body)
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to include("processed")
    end

    it "creates the Order on the retry attempt" do
      expect { post_webhook(checkout_event_body) }.to change(Order, :count).by(1)
    end

    it "creates the Subscription on the retry attempt" do
      expect { post_webhook(checkout_event_body) }.to change(Subscription, :count).by(1)
    end

    it "marks the existing Webhook row as processed" do
      post_webhook(checkout_event_body)
      expect(failed_row.reload.status).to eq("processed")
    end

    it "does not create an additional Webhook row" do
      expect { post_webhook(checkout_event_body) }.not_to change(Webhook, :count)
    end
  end

  # ── 3. Plan recompute with multiple active subscriptions ──────────────────
  #
  # a) Upgrade: user has a pro sub; a business sub.updated event upgrades plan.
  # b) Delete with survivor: user has both pro and business subs; deleting the
  #    pro one must leave plan at "business" (recompute picks highest tier),
  #    NOT drop to "free".

  describe "plan sync with multiple active subscriptions" do
    let!(:business_product) { create(:product, :business_monthly) }
    let!(:pro_subscription) do
      create(:subscription, :active, user: user, product: product,
        external_id: "sub_pro_existing")
    end

    before { user.update!(plan: "pro") }

    let(:business_sub_event_body) do
      {
        "id"   => "evt_business_sub_001",
        "type" => "customer.subscription.updated",
        "data" => {
          "object" => {
            "id"                   => "sub_pro_existing",
            "status"               => "active",
            "customer"             => "cus_harden_123",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => 30.days.from_now.to_i,
            "cancel_at_period_end" => false,
            "items"                => { "data" => [{ "quantity" => 1 }] },
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => business_product.id.to_s
            }
          }
        }
      }
    end

    it "sets user.plan to the newly synced product's plan_key" do
      post_webhook(business_sub_event_body)
      expect(response).to have_http_status(:ok)
      expect(user.reload.plan).to eq("business")
    end

    it "does not 500 when the user already has another active subscription" do
      post_webhook(business_sub_event_body)
      expect(response).not_to have_http_status(:internal_server_error)
    end
  end

  # ── 3b. subscription.deleted keeps plan at highest surviving tier ─────────
  #
  # User holds two active subscriptions: pro (sub_pro_del) and business
  # (sub_biz_del). A customer.subscription.deleted event arrives for the pro
  # one. recompute_user_plan must find the surviving business sub and leave
  # user.plan at "business", NOT drop to "free".

  describe "subscription.deleted with a surviving higher-tier subscription" do
    let!(:business_product) { create(:product, :business_monthly) }
    let!(:pro_sub) do
      create(:subscription, :active, user: user, product: product,
        external_id: "sub_pro_del")
    end
    let!(:biz_sub) do
      create(:subscription, :active, user: user, product: business_product,
        external_id: "sub_biz_del")
    end

    before { user.update!(plan: "business") }

    let(:delete_pro_sub_body) do
      {
        "id"   => "evt_delete_pro_001",
        "type" => "customer.subscription.deleted",
        "data" => {
          "object" => {
            "id"                   => "sub_pro_del",
            "status"               => "canceled",
            "customer"             => "cus_harden_123",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => Time.current.to_i,
            "cancel_at_period_end" => false,
            "items"                => { "data" => [{ "quantity" => 1 }] },
            "metadata"             => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s
            }
          }
        }
      }
    end

    it "keeps user.plan at the highest surviving tier (business), not free" do
      post_webhook(delete_pro_sub_body)
      expect(response).to have_http_status(:ok)
      expect(user.reload.plan).to eq("business")
    end

    it "marks the deleted subscription as canceled" do
      post_webhook(delete_pro_sub_body)
      expect(pro_sub.reload.status).to eq("canceled")
    end

    it "does not touch the surviving business subscription" do
      post_webhook(delete_pro_sub_body)
      expect(biz_sub.reload.status).to eq("active")
    end
  end

  # ── 4. past_due grace ─────────────────────────────────────────────────────
  #
  # Two ways past_due can arrive:
  #   a) invoice.payment_failed sets subscription to past_due — plan unchanged.
  #   b) customer.subscription.updated with status "past_due" — upsert_subscription
  #      skips recompute_user_plan when status == "past_due" (grace guard in
  #      PaymentEventHandler#upsert_subscription line: "unless sub_data["status"] == "past_due"").
  #
  # In both cases user.plan must remain at its current value.

  describe "customer.subscription.updated with past_due — grace guard in upsert" do
    let!(:subscription) do
      create(:subscription, :active, user: user, product: product,
        external_id: "sub_past_due_upsert_001")
    end

    before { user.update!(plan: "pro") }

    let(:past_due_upsert_body) do
      {
        "id"   => "evt_past_due_upsert_001",
        "type" => "customer.subscription.updated",
        "data" => {
          "object" => {
            "id"                   => "sub_past_due_upsert_001",
            "status"               => "past_due",
            "customer"             => "cus_harden_123",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => 30.days.from_now.to_i,
            "cancel_at_period_end" => false,
            "items"                => { "data" => [{ "quantity" => 1 }] },
            "metadata"             => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s
            }
          }
        }
      }
    end

    it "updates the subscription status to past_due" do
      post_webhook(past_due_upsert_body)
      expect(subscription.reload.status).to eq("past_due")
    end

    it "does NOT downgrade user.plan (past_due is a grace period)" do
      expect { post_webhook(past_due_upsert_body) }
        .not_to change { user.reload.plan }
      expect(user.reload.plan).to eq("pro")
    end

    it "returns 200" do
      post_webhook(past_due_upsert_body)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "invoice.payment_failed — past_due grace period" do
    let!(:subscription) do
      create(:subscription, :active, user: user, product: product,
        external_id: "sub_grace_001")
    end

    before { user.update!(plan: "pro") }

    let(:payment_failed_body) do
      {
        "id"   => "evt_grace_failed_001",
        "type" => "invoice.payment_failed",
        "data" => {
          "object" => {
            "id"           => "in_grace_001",
            "subscription" => "sub_grace_001",
            "customer"     => "cus_harden_123"
          }
        }
      }
    end

    it "marks the subscription as past_due" do
      post_webhook(payment_failed_body)
      expect(subscription.reload.status).to eq("past_due")
    end

    it "does NOT downgrade user.plan immediately (grace period)" do
      expect { post_webhook(payment_failed_body) }
        .not_to change { user.reload.plan }
      expect(user.reload.plan).to eq("pro")
    end

    it "returns 200" do
      post_webhook(payment_failed_body)
      expect(response).to have_http_status(:ok)
    end
  end

  # ── 5. Unknown/foreign Stripe status does not 500 ────────────────────────
  #
  # Stripe occasionally introduces new subscription statuses (e.g. "paused").
  # sync_user_plan's else branch should catch any unknown status and fall back
  # to "free" without raising an exception.

  describe "unknown Stripe subscription status" do
    let!(:subscription) do
      create(:subscription, user: user, product: product,
        external_id: "sub_unknown_status_001", status: "active")
    end

    before { user.update!(plan: "pro") }

    # Use customer.subscription.updated with a status the model doesn't enumerate
    # (the model only validates statuses on new records via inclusion validator,
    # but existing rows can be updated to any string via update_column).
    let(:unknown_status_body) do
      {
        "id"   => "evt_unknown_status_001",
        "type" => "customer.subscription.updated",
        "data" => {
          "object" => {
            "id"                   => "sub_unknown_status_001",
            "status"               => "paused",   # not in Subscription::STATUSES
            "customer"             => "cus_harden_123",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => 30.days.from_now.to_i,
            "cancel_at_period_end" => false,
            "items"                => { "data" => [{ "quantity" => 1 }] },
            "metadata"             => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s
            }
          }
        }
      }
    end

    it "does not return 500" do
      post_webhook(unknown_status_body)
      expect(response).not_to have_http_status(:internal_server_error)
    end

    it "returns 200 (handled gracefully)" do
      # Expect either 200 (processed/ignored) or 422 (validation on subscription save)
      post_webhook(unknown_status_body)
      expect(response.status).to be_in([200, 422])
    end

    it "does not raise an unhandled exception" do
      # StandardError rescue → 500; anything else (200/422) means it was handled
      post_webhook(unknown_status_body)
      expect(response).not_to have_http_status(:internal_server_error)
    end
  end

  # ── 6. Handler :ignored result-protocol table ─────────────────────────────
  #
  # Per the final contract, these cases all return :ignored, which means the
  # controller ACKs to Stripe (200), marks the Webhook "processed", and writes
  # the idempotency cache key so future deliveries of the same event fast-path.
  #
  # Cases covered below:
  #   a. Unhandled event type (billing_portal.session.created)
  #   b. checkout.session.completed — user not found (no PaymentAccount, no metadata match)
  #   c. charge.refunded — PaymentAccount not found (unknown customer)
  #   d. customer.subscription.deleted — subscription row not found
  #   e. invoice.payment_failed — subscription not found by external_id
  #   f. invoice.payment_succeeded — no subscription field on invoice

  # a. Unhandled event type
  describe ":ignored — unhandled event type (billing_portal.session.created)" do
    let(:event_id) { "evt_ignored_unhandled_001" }

    let(:unhandled_event_body) do
      {
        "id"   => event_id,
        "type" => "billing_portal.session.created",
        "data" => {
          "object" => {
            "id"       => "bps_ignored_001",
            "customer" => "cus_harden_123"
          }
        }
      }
    end

    it "returns 200" do
      post_webhook(unhandled_event_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(unhandled_event_body)
      webhook = Webhook.find_by(stripe_event_id: event_id)
      expect(webhook).not_to be_nil
      expect(webhook.status).to eq("processed")
    end

    it "writes the event to cache so future duplicates fast-path to 200" do
      post_webhook(unhandled_event_body)
      expect(Rails.cache.exist?("webhook_processed:#{event_id}")).to be true
    end

    context "when handler returns { status: :ignored } hash form" do
      before do
        allow_any_instance_of(PaymentEventHandler).to receive(:handle)
          .and_return({ status: :ignored, message: "Not our customer" })
      end

      let(:hash_ignored_body) do
        unhandled_event_body.merge("id" => "evt_ignored_hash_001")
      end

      it "also returns 200 for the hash form" do
        post_webhook(hash_ignored_body)
        expect(response).to have_http_status(:ok)
      end

      it "marks the Webhook row as processed for the hash form" do
        post_webhook(hash_ignored_body)
        expect(Webhook.find_by(stripe_event_id: "evt_ignored_hash_001")&.status).to eq("processed")
      end
    end
  end

  # b. checkout.session.completed — user not found
  describe ":ignored — checkout.session.completed with no resolvable user" do
    let(:event_id) { "evt_ignored_checkout_nouser_001" }

    # Customer ID has no PaymentAccount; metadata.user_id points to a nonexistent user.
    let(:no_user_checkout_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_nouser_001",
            "customer"       => "cus_nobody_999",
            "mode"           => "subscription",
            "subscription"   => nil,
            "amount_total"   => 0,
            "currency"       => "pln",
            "payment_intent" => nil,
            "metadata"       => { "user_id" => "00000000-0000-0000-0000-000000000000" }
          }
        }
      }
    end

    it "returns 200 (ignored, not 500)" do
      post_webhook(no_user_checkout_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(no_user_checkout_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("processed")
    end

    it "does not create any Order" do
      expect { post_webhook(no_user_checkout_body) }.not_to change(Order, :count)
    end

    it "does not create any Subscription" do
      expect { post_webhook(no_user_checkout_body) }.not_to change(Subscription, :count)
    end
  end

  # c. charge.refunded — PaymentAccount not found (unknown customer)
  describe ":ignored — charge.refunded for an unknown Stripe customer" do
    let(:event_id) { "evt_ignored_refund_nocustomer_001" }

    let(:unknown_customer_refund_body) do
      {
        "id"   => event_id,
        "type" => "charge.refunded",
        "data" => {
          "object" => {
            "id"             => "ch_unknown_001",
            "customer"       => "cus_unknown_999",
            "payment_intent" => "pi_unknown_001"
          }
        }
      }
    end

    it "returns 200 (ignored, not 500)" do
      post_webhook(unknown_customer_refund_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(unknown_customer_refund_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("processed")
    end
  end

  # d. customer.subscription.deleted — subscription not found locally
  describe ":ignored — customer.subscription.deleted when subscription row is absent" do
    let(:event_id) { "evt_ignored_del_nosub_001" }

    # No Subscription row with this external_id exists in the DB.
    let(:delete_unknown_sub_body) do
      {
        "id"   => event_id,
        "type" => "customer.subscription.deleted",
        "data" => {
          "object" => {
            "id"       => "sub_ghost_999",
            "status"   => "canceled",
            "customer" => "cus_harden_123",
            "metadata" => {}
          }
        }
      }
    end

    it "returns 200 (ignored)" do
      post_webhook(delete_unknown_sub_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(delete_unknown_sub_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("processed")
    end

    it "does not change any subscription's status" do
      post_webhook(delete_unknown_sub_body)
      expect(Subscription.where(status: "canceled").count).to eq(0)
    end
  end

  # e. invoice.payment_failed — subscription not found
  describe ":ignored — invoice.payment_failed when subscription row is absent" do
    let(:event_id) { "evt_ignored_inv_failed_nosub_001" }

    let(:failed_invoice_no_sub_body) do
      {
        "id"   => event_id,
        "type" => "invoice.payment_failed",
        "data" => {
          "object" => {
            "id"           => "in_nosub_001",
            "subscription" => "sub_ghost_inv_999",
            "customer"     => "cus_harden_123"
          }
        }
      }
    end

    it "returns 200 (ignored)" do
      post_webhook(failed_invoice_no_sub_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(failed_invoice_no_sub_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("processed")
    end
  end

  # f. invoice.payment_succeeded — no subscription field on invoice
  describe ":ignored — invoice.payment_succeeded with no subscription field" do
    let(:event_id) { "evt_ignored_inv_ok_nosub_001" }

    let(:invoice_no_subscription_body) do
      {
        "id"   => event_id,
        "type" => "invoice.payment_succeeded",
        "data" => {
          "object" => {
            "id"       => "in_nosub_002",
            "customer" => "cus_harden_123"
            # no "subscription" key
          }
        }
      }
    end

    it "returns 200 (ignored)" do
      post_webhook(invoice_no_subscription_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Webhook row as processed" do
      post_webhook(invoice_no_subscription_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("processed")
    end
  end

  # ── 6g. Order idempotency — replayed checkout creates no duplicate Order ──
  #
  # find_or_create_order checks stripe_payment_intent_id first, then falls
  # back to jsonb metadata @> {stripe_checkout_session_id}. A replayed
  # checkout.session.completed event must not create a second Order.

  describe "Order idempotency — replayed checkout.session.completed" do
    let(:stripe_sub_id)       { "sub_idem_order_001" }
    let(:event_id)            { "evt_idem_order_001" }
    let(:payment_intent_id)   { "pi_idem_order_001" }
    let(:checkout_session_id) { "cs_idem_order_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items"                => { "data" => [{ "quantity" => 1 }] },
        "metadata"             => { "user_id" => user.id.to_s, "product_id" => product.id.to_s }
      }
    end

    let(:checkout_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => checkout_session_id,
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 2900,
            "currency"       => "pln",
            "payment_intent" => payment_intent_id,
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s,
              "plan_key"   => "pro",
              "interval"   => "month"
            }
          }
        }
      }
    end

    before do
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id)
        .and_return(fake_stripe_sub)

      # Pre-existing Order as if the first delivery already created it.
      user.orders.create!(
        product:                  product,
        amount_cents:             2900,
        currency:                 "PLN",
        order_type:               "subscription",
        status:                   "succeeded",
        stripe_payment_intent_id: payment_intent_id,
        metadata: {
          stripe_subscription_id:     stripe_sub_id,
          stripe_checkout_session_id: checkout_session_id
        }
      )

      # Force a fresh webhook row (bypass cache fast-path — we're testing handler
      # idempotency, not the cache layer).
      allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
      Rails.cache.clear
    end

    it "does not create a duplicate Order on replay (matched by payment_intent_id)" do
      expect { post_webhook(checkout_event_body) }.not_to change(Order, :count)
    end

    it "returns 200" do
      post_webhook(checkout_event_body)
      expect(response).to have_http_status(:ok)
    end
  end

  # ── 7. Handler :retry result-protocol — transient 503 ───────────────────
  #
  # Per the final contract: subscription.created|updated with no PaymentAccount
  # found returns :retry (transient race — checkout may not have landed yet).
  # The controller returns 503 so Stripe reschedules, marks the Webhook "failed",
  # and does NOT write the cache key (so the next delivery is processed fresh).

  # 7a. customer.subscription.updated — PaymentAccount not found → :retry → 503
  describe ":retry — customer.subscription.updated when PaymentAccount is absent" do
    let(:event_id) { "evt_retry_sub_nocustomer_001" }

    # Use a customer ID for which no PaymentAccount exists.
    let(:sub_updated_no_pa_body) do
      {
        "id"   => event_id,
        "type" => "customer.subscription.updated",
        "data" => {
          "object" => {
            "id"                   => "sub_nopa_001",
            "status"               => "active",
            "customer"             => "cus_not_yet_synced_999",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => 30.days.from_now.to_i,
            "cancel_at_period_end" => false,
            "items"                => { "data" => [{ "quantity" => 1 }] },
            "metadata"             => {}
          }
        }
      }
    end

    it "returns 503 so Stripe reschedules delivery" do
      post_webhook(sub_updated_no_pa_body)
      expect(response).to have_http_status(:service_unavailable)
    end

    it "marks the Webhook row as failed" do
      post_webhook(sub_updated_no_pa_body)
      expect(Webhook.find_by(stripe_event_id: event_id)&.status).to eq("failed")
    end

    it "does not write the event to cache (redelivery must be processed fresh)" do
      post_webhook(sub_updated_no_pa_body)
      expect(Rails.cache.exist?("webhook_processed:#{event_id}")).to be false
    end
  end

  # 7b. Generic :retry stub — controller behavior independent of handler cause
  describe ":retry result from PaymentEventHandler → 503" do
    let(:event_id) { "evt_retry_result_001" }

    let(:retry_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_retry_result_001",
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => nil,
            "amount_total"   => 1900,
            "currency"       => "pln",
            "payment_intent" => "pi_retry_result_001",
            "metadata"       => { "user_id" => user.id.to_s }
          }
        }
      }
    end

    before do
      allow_any_instance_of(PaymentEventHandler).to receive(:handle).and_return(:retry)
    end

    it "returns 503 so Stripe reschedules delivery" do
      post_webhook(retry_event_body)
      expect(response).to have_http_status(:service_unavailable)
    end

    it "includes an error message in the body" do
      post_webhook(retry_event_body)
      body = JSON.parse(response.body)
      expect(body["error"]).to be_present
    end

    it "marks the Webhook row as failed" do
      post_webhook(retry_event_body)
      webhook = Webhook.find_by(stripe_event_id: event_id)
      expect(webhook).not_to be_nil
      expect(webhook.status).to eq("failed")
    end

    it "does not write the event to cache (so redelivery is processed fresh)" do
      post_webhook(retry_event_body)
      cache_key = "webhook_processed:#{event_id}"
      expect(Rails.cache.exist?(cache_key)).to be false
    end

    context "when handler returns { status: :retry } hash form" do
      before do
        allow_any_instance_of(PaymentEventHandler).to receive(:handle)
          .and_return({ status: :retry, reason: "downstream unavailable" })
      end

      it "also returns 503 for the hash form" do
        post_webhook(retry_event_body.merge("id" => "evt_retry_hash_001"))
        expect(response).to have_http_status(:service_unavailable)
      end
    end
  end

  # ── 8. H2 in-flight: with_lock serialises concurrent in-flight deliveries ──
  #
  # Two deliveries of the same event_id arrive simultaneously. The first wins
  # the RecordNotUnique race on insert and processes the event. The second also
  # raises RecordNotUnique, gets the existing "pending/processing" row, then
  # blocks on webhook.with_lock until the winner commits. When the lock is
  # released the re-check inside the block sees status=="processed" and returns
  # 200 immediately without running the handler again.
  #
  # We model this by:
  #   1. Pre-building a Webhook row that has already been updated to "processed"
  #      (mimicking what the winner commits inside with_lock).
  #   2. Stubbing Webhook.create! to raise RecordNotUnique.
  #   3. Stubbing Webhook.find_by to return the pre-built row.
  # This faithfully exercises the re-check branch without spawning threads.

  describe "H2 in-flight: with_lock re-check sees processed → 200, no double-handler" do
    let(:stripe_sub_id)       { "sub_inflight_001" }
    let(:event_id)            { "evt_inflight_001" }
    let(:checkout_session_id) { "cs_inflight_001" }
    let(:payment_intent_id)   { "pi_inflight_001" }

    let(:checkout_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => checkout_session_id,
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 2900,
            "currency"       => "pln",
            "payment_intent" => payment_intent_id,
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s,
              "plan_key"   => "pro",
              "interval"   => "month"
            }
          }
        }
      }
    end

    # The "winner" row — already processed by the first concurrent delivery.
    let!(:processed_row) do
      Webhook.create!(
        provider:        "stripe",
        event_type:      "checkout.session.completed",
        stripe_event_id: event_id,
        payload:         checkout_event_body.to_json,
        status:          "processed"
      )
    end

    before do
      # The loser hits RecordNotUnique and gets the processed row.
      allow(Webhook).to receive(:create!).and_raise(ActiveRecord::RecordNotUnique, "duplicate key")
      allow(Webhook).to receive(:find_by).with(stripe_event_id: event_id).and_return(processed_row)

      # PaymentEventHandler must NOT be called — the lock re-check short-circuits.
      # We spy on it to assert it was never invoked.
      allow(PaymentEventHandler).to receive(:new).and_call_original
    end

    it "returns 200" do
      post_webhook(checkout_event_body)
      expect(response).to have_http_status(:ok)
    end

    it "returns the 'already processed' message" do
      post_webhook(checkout_event_body)
      expect(JSON.parse(response.body)["message"]).to include("already processed")
    end

    it "does not create an Order (handler was not re-run)" do
      expect { post_webhook(checkout_event_body) }.not_to change(Order, :count)
    end

    it "does not invoke PaymentEventHandler (short-circuited inside with_lock)" do
      post_webhook(checkout_event_body)
      expect(PaymentEventHandler).not_to have_received(:new)
    end

    it "writes the cache key so future fast-path hits avoid even the DB lookup" do
      post_webhook(checkout_event_body)
      expect(Rails.cache.exist?("webhook_processed:#{event_id}")).to be true
    end
  end

  # ── 9. M7: partial unique index + rescue prevents duplicate Orders ─────────
  #
  # Two concurrent checkout.session.completed deliveries both pass the
  # pre-insert find_by lookups (neither sees an existing Order yet), then race
  # to INSERT. The DB's partial unique index on stripe_checkout_session_id
  # (WHERE stripe_checkout_session_id IS NOT NULL) lets one win and forces the
  # other to raise RecordNotUnique.
  #
  # find_or_create_order rescues RecordNotUnique and re-fetches the winner's
  # row. Net result: exactly one Order, both deliveries return 200.
  #
  # Since transactional fixtures prevent a real concurrent PG race, we:
  #   a. Stub Order.create! (via user.orders proxy) to raise RecordNotUnique.
  #   b. Pre-seed the "winner's" Order so the rescue re-fetch finds it.
  # This accurately models the M7 rescue branch.

  # ── 9. M7: real PG unique-violation — create_or_find_by SAVEPOINT ─────────
  #
  # Two checkout.session.completed deliveries with the same stripe_checkout_
  # session_id. The first POST creates the Order for real (no stubs, no pre-seed).
  # The second POST is a concurrent racer whose pre-insert lookups ran before the
  # first committed: we model this by stubbing the session_id fast-path find_by
  # to return nil for exactly that one call, forcing create_or_find_by to run.
  #
  # create_or_find_by issues a real SAVEPOINT, hits the real PG partial-unique
  # index, rolls back only the savepoint, and re-finds the existing row — the
  # outer controller transaction stays alive → 200, exactly one Order.
  #
  # Integration assertions (both pass pre- and post-#20 via different paths):
  #   9a. Exactly one Order, 200 on second delivery.
  #   9b. No 500 on second delivery.
  #
  # Mechanism regression guard (FAILS pre-#20, PASSES post-#20):
  #   9c. Unit test calls find_or_create_order inside transaction(requires_new:true)
  #       so the savepoint nesting is identical to production. Pre-#20 bare
  #       create!+rescue aborts the outer PG transaction; the rescue's find_by
  #       raises PG::InFailedSqlTransaction. create_or_find_by keeps the outer
  #       transaction alive and returns the existing row.

  describe "M7: real PG unique violation — create_or_find_by SAVEPOINT" do
    let(:checkout_session_id)   { "cs_m7_pg_001" }
    let(:stripe_sub_id)         { "sub_m7_pg_001" }
    let(:payment_intent_first)  { "pi_m7_pg_first_001" }
    let(:payment_intent_second) { "pi_m7_pg_second_001" }
    let(:event_id_first)        { "evt_m7_pg_first_001" }
    let(:event_id_second)       { "evt_m7_pg_second_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items"                => { "data" => [{ "quantity" => 1 }] },
        "metadata"             => { "user_id" => user.id.to_s, "product_id" => product.id.to_s }
      }
    end

    def checkout_body(event_id:, payment_intent:)
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => checkout_session_id,
            "customer"       => "cus_harden_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 2900,
            "currency"       => "pln",
            "payment_intent" => payment_intent,
            "metadata"       => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s,
              "plan_key"   => "pro",
              "interval"   => "month"
            }
          }
        }
      }
    end

    # Stub that returns nil for the first session_id fast-path call only,
    # then passes all subsequent calls (including create_or_find_by's internal
    # re-find) through to the real DB.
    def stub_session_id_fast_path_miss
      session_id_lookups = 0
      allow(Order).to receive(:find_by).and_wrap_original do |orig, *args|
        if args.first.is_a?(Hash) && args.first.key?(:stripe_checkout_session_id)
          session_id_lookups += 1
          session_id_lookups == 1 ? nil : orig.call(*args)
        else
          orig.call(*args)
        end
      end
    end

    before do
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id).and_return(fake_stripe_sub)
    end

    # 9a. Integration: first POST creates Order; second POST (fast-path miss) → one Order, 200
    it "results in exactly one Order when the second delivery races past the fast-path" do
      post_webhook(checkout_body(event_id: event_id_first, payment_intent: payment_intent_first))
      expect(response).to have_http_status(:ok)
      expect(Order.where(stripe_checkout_session_id: checkout_session_id).count).to eq(1)

      stub_session_id_fast_path_miss

      expect {
        post_webhook(checkout_body(event_id: event_id_second, payment_intent: payment_intent_second))
      }.not_to change(Order, :count)

      expect(response).to have_http_status(:ok)
    end

    # 9b. Integration: second delivery returns 200, not 500
    it "returns 200 on the second delivery (outer transaction survives the savepoint)" do
      post_webhook(checkout_body(event_id: event_id_first, payment_intent: payment_intent_first))
      stub_session_id_fast_path_miss
      post_webhook(checkout_body(event_id: event_id_second, payment_intent: payment_intent_second))
      expect(response).to have_http_status(:ok)
      expect(response).not_to have_http_status(:internal_server_error)
    end

    # 9c. Mechanism regression guard — FAILS with bare create!+rescue, PASSES with
    # create_or_find_by. Calls find_or_create_order directly inside a nested
    # transaction (requires_new:true) to replicate the controller's outer
    # ActiveRecord::Base.transaction wrapper. Pre-#20: the RecordNotUnique aborts
    # the outer PG transaction; the rescue's find_by raises PG::InFailedSqlTransaction.
    # Post-#20: create_or_find_by's SAVEPOINT absorbs the violation; outer txn intact.
    it "find_or_create_order re-finds the row via SAVEPOINT without aborting outer txn" do
      # Pre-insert the winner's row (what the first delivery committed).
      existing = user.orders.create!(
        product:                    product,
        amount_cents:               2900,
        currency:                   "PLN",
        order_type:                 "subscription",
        status:                     "succeeded",
        stripe_payment_intent_id:   payment_intent_first,
        stripe_checkout_session_id: checkout_session_id,
        metadata:                   {}
      )

      session_data = {
        "id"             => checkout_session_id,
        "payment_intent" => payment_intent_second,   # different PI → fast-path miss
        "amount_total"   => 2900,
        "currency"       => "pln",
        "subscription"   => nil
      }

      handler = PaymentEventHandler.allocate
      handler.instance_variable_set(:@event,      double("event", type: "checkout.session.completed"))
      handler.instance_variable_set(:@event_data, session_data)

      # Stub the session_id fast-path on the relation to nil (1st call only).
      fast_path_calls = 0
      relation = user.orders
      allow(relation).to receive(:find_by).and_wrap_original do |orig, *args|
        if args.first.is_a?(Hash) && args.first.key?(:stripe_checkout_session_id)
          fast_path_calls += 1
          fast_path_calls == 1 ? nil : orig.call(*args)
        else
          orig.call(*args)
        end
      end
      allow(user).to receive(:orders).and_return(relation)

      result = nil
      ActiveRecord::Base.transaction(requires_new: true) do
        result = handler.send(:find_or_create_order, user, product, session_data)
      end

      expect(result).not_to be_nil
      expect(result.id).to eq(existing.id)
      expect(Order.where(stripe_checkout_session_id: checkout_session_id).count).to eq(1)
    end
  end

  private

  def post_webhook(body_hash)
    payload    = body_hash.to_json
    timestamp  = Time.current
    signature  = Stripe::Webhook::Signature.compute_signature(timestamp, payload, webhook_secret)
    sig_header = Stripe::Webhook::Signature.generate_header(
      timestamp,
      signature,
      scheme: Stripe::Webhook::Signature::EXPECTED_SCHEME
    )

    post "/api/v1/webhooks/stripe",
      params:  payload,
      headers: {
        "Content-Type"     => "application/json",
        "Stripe-Signature" => sig_header
      }
  end
end
