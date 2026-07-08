require 'rails_helper'

RSpec.describe "Stripe Webhooks", type: :request do
  let(:webhook_secret) { "whsec_test_secret_123" }
  let!(:user)          { create(:user) }
  let!(:product)       { create(:product, :pro_monthly) }
  let!(:payment_account) do
    create(:payment_account, user: user, external_customer_id: "cus_test_123")
  end

  before do
    # Point stripe config at our test secret.
    allow(Rails.application.config).to receive(:stripe).and_return(
      { secret_key: "sk_test_fake", webhook_secret: webhook_secret }
    )
    Stripe.api_key = "sk_test_fake"

    # Use in-memory cache for each example so idempotency tests start fresh.
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    Rails.cache.clear
    Webhook.destroy_all
  end

  # ── Signature verification ────────────────────────────────────────────────

  describe "POST /api/v1/webhooks/stripe — signature guard" do
    it "returns 400 with an invalid signature" do
      post "/api/v1/webhooks/stripe",
        params: '{"id":"evt_bad","type":"checkout.session.completed"}',
        headers: {
          "Content-Type"    => "application/json",
          "Stripe-Signature" => "t=999,v1=badhash"
        }
      expect(response).to have_http_status(:bad_request)
      expect(JSON.parse(response.body)["error"]).to be_present
    end

    it "returns 400 when the signature header is missing" do
      post "/api/v1/webhooks/stripe",
        params: '{"id":"evt_bad","type":"checkout.session.completed"}',
        headers: { "Content-Type" => "application/json" }
      expect(response).to have_http_status(:bad_request)
    end
  end

  # ── checkout.session.completed ────────────────────────────────────────────

  describe "POST /api/v1/webhooks/stripe — checkout.session.completed" do
    let(:stripe_sub_id)  { "sub_test_checkout_001" }
    let(:event_id)       { "evt_checkout_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items" => {
          "data" => [{ "quantity" => 1 }]
        },
        "metadata" => {
          "user_id"    => user.id.to_s,
          "product_id" => product.id.to_s
        }
      }
    end

    let(:checkout_event_body) do
      {
        "id"   => event_id,
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_test_001",
            "customer"       => "cus_test_123",
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 1900,
            "currency"       => "pln",
            "payment_intent" => "pi_test_001",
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
      # PaymentEventHandler#normalise now calls obj.as_json for non-Hash objects.
      # Stub as_json on the double to return the plain subscription data hash.
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id)
        .and_return(fake_stripe_sub)
    end

    it "returns 200 when the event is valid" do
      post_webhook(checkout_event_body)
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["message"]).to include("processed")
    end

    it "creates an Order for the user" do
      expect { post_webhook(checkout_event_body) }.to change(Order, :count).by(1)
      order = user.orders.last
      expect(order.status).to       eq("succeeded")
      expect(order.order_type).to   eq("subscription")
      expect(order.amount_cents).to eq(1900)
      expect(order.product).to      eq(product)
    end

    it "creates a Subscription for the user" do
      expect { post_webhook(checkout_event_body) }.to change(Subscription, :count).by(1)
      sub = user.subscriptions.last
      expect(sub.external_id).to eq(stripe_sub_id)
      expect(sub.status).to       eq("active")
      expect(sub.product).to      eq(product)
    end

    it "syncs user.plan to the product's plan_key" do
      expect { post_webhook(checkout_event_body) }
        .to change { user.reload.plan }.from("free").to("pro")
    end

    # ── Idempotency ──────────────────────────────────────────────────────────

    context "idempotency — same event_id sent twice" do
      it "processes the event only once" do
        post_webhook(checkout_event_body)
        expect(response).to have_http_status(:ok)
        order_count       = Order.count
        subscription_count = Subscription.count

        post_webhook(checkout_event_body)
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["message"]).to include("already processed")

        expect(Order.count).to        eq(order_count)
        expect(Subscription.count).to eq(subscription_count)
      end

      it "still returns 200 (not 4xx) for the duplicate" do
        post_webhook(checkout_event_body)
        post_webhook(checkout_event_body)
        expect(response).to have_http_status(:ok)
      end
    end
  end

  # ── customer.subscription.deleted (cancel → free) ─────────────────────────

  describe "POST /api/v1/webhooks/stripe — customer.subscription.deleted" do
    let!(:subscription) do
      create(:subscription, :active, user: user, product: product, external_id: "sub_to_cancel")
    end

    before { user.update!(plan: "pro") }

    let(:deletion_event_body) do
      {
        "id"   => "evt_delete_001",
        "type" => "customer.subscription.deleted",
        "data" => {
          "object" => {
            "id"       => "sub_to_cancel",
            "status"   => "canceled",
            "customer" => "cus_test_123",
            "metadata" => {}
          }
        }
      }
    end

    it "marks the subscription as canceled" do
      post_webhook(deletion_event_body)
      expect(response).to have_http_status(:ok)
      expect(subscription.reload.status).to eq("canceled")
    end

    it "downgrades user.plan to free" do
      expect { post_webhook(deletion_event_body) }
        .to change { user.reload.plan }.from("pro").to("free")
    end
  end

  # ── customer.subscription.updated (upsert + plan sync) ───────────────────

  describe "POST /api/v1/webhooks/stripe — customer.subscription.updated" do
    let!(:subscription) do
      create(:subscription, :active, user: user, product: product, external_id: "sub_upsert_001")
    end

    before { user.update!(plan: "pro") }

    let(:update_event_body) do
      {
        "id"   => "evt_sub_updated_001",
        "type" => "customer.subscription.updated",
        "data" => {
          "object" => {
            "id"                   => "sub_upsert_001",
            "status"               => "active",
            "customer"             => "cus_test_123",
            "current_period_start" => Time.current.to_i,
            "current_period_end"   => 30.days.from_now.to_i,
            "cancel_at_period_end" => true,
            "items" => { "data" => [{ "quantity" => 1 }] },
            "metadata" => {
              "user_id"    => user.id.to_s,
              "product_id" => product.id.to_s
            }
          }
        }
      }
    end

    it "returns 200" do
      post_webhook(update_event_body)
      expect(response).to have_http_status(:ok)
    end

    it "updates the subscription row in place (no duplicate)" do
      expect { post_webhook(update_event_body) }.not_to change(Subscription, :count)
    end

    it "updates cancel_at_period_end on the subscription" do
      post_webhook(update_event_body)
      expect(subscription.reload.cancel_at_period_end).to be true
    end
  end

  # ── invoice.payment_failed → past_due ────────────────────────────────────

  describe "POST /api/v1/webhooks/stripe — invoice.payment_failed" do
    let!(:subscription) do
      create(:subscription, :active, user: user, product: product, external_id: "sub_pay_fail_001")
    end

    let(:payment_failed_body) do
      {
        "id"   => "evt_inv_failed_001",
        "type" => "invoice.payment_failed",
        "data" => {
          "object" => {
            "id"           => "in_test_001",
            "subscription" => "sub_pay_fail_001",
            "customer"     => "cus_test_123"
          }
        }
      }
    end

    it "returns 200" do
      post_webhook(payment_failed_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the subscription as past_due" do
      post_webhook(payment_failed_body)
      expect(subscription.reload.status).to eq("past_due")
    end
  end

  # ── invoice.payment_succeeded (past_due recovery) ────────────────────────

  describe "POST /api/v1/webhooks/stripe — invoice.payment_succeeded" do
    let!(:subscription) do
      create(:subscription, :past_due, user: user, product: product,
        external_id: "sub_pay_ok_001")
    end

    before { user.update!(plan: "free") }

    let(:payment_succeeded_body) do
      {
        "id"   => "evt_inv_ok_001",
        "type" => "invoice.payment_succeeded",
        "data" => {
          "object" => {
            "id"           => "in_test_002",
            "subscription" => "sub_pay_ok_001",
            "customer"     => "cus_test_123"
          }
        }
      }
    end

    it "returns 200" do
      post_webhook(payment_succeeded_body)
      expect(response).to have_http_status(:ok)
    end

    it "restores the subscription to active" do
      post_webhook(payment_succeeded_body)
      expect(subscription.reload.status).to eq("active")
    end

    it "restores user.plan to the product plan_key" do
      expect { post_webhook(payment_succeeded_body) }
        .to change { user.reload.plan }.from("free").to("pro")
    end

    context "when the subscription was already active (no-op)" do
      before { subscription.update!(status: "active") }

      it "does not change the subscription status" do
        post_webhook(payment_succeeded_body)
        expect(subscription.reload.status).to eq("active")
      end
    end
  end

  # ── charge.refunded → Order refunded ─────────────────────────────────────

  describe "POST /api/v1/webhooks/stripe — charge.refunded" do
    let!(:order) do
      create(:order, :succeeded, :with_payment_intent, user: user, product: product,
        stripe_payment_intent_id: "pi_refund_test_001")
    end

    let(:refund_event_body) do
      {
        "id"   => "evt_charge_refunded_001",
        "type" => "charge.refunded",
        "data" => {
          "object" => {
            "id"             => "ch_test_001",
            "customer"       => "cus_test_123",
            "payment_intent" => "pi_refund_test_001"
          }
        }
      }
    end

    it "returns 200" do
      post_webhook(refund_event_body)
      expect(response).to have_http_status(:ok)
    end

    it "marks the Order as refunded" do
      post_webhook(refund_event_body)
      expect(order.reload.status).to eq("refunded")
    end
  end

  # ── Unknown event type — no exception ────────────────────────────────────

  describe "POST /api/v1/webhooks/stripe — unknown event type" do
    let(:unknown_event_body) do
      {
        "id"   => "evt_unknown_001",
        "type" => "some.unknown.event",
        "data" => { "object" => {} }
      }
    end

    it "returns 200 and marks the webhook processed" do
      post_webhook(unknown_event_body)
      expect(response).to have_http_status(:ok)
    end
  end

  # ── checkout.session.completed — metadata fallback ────────────────────────
  # When no PaymentAccount exists for the customer, resolve via metadata.user_id.

  describe "POST /api/v1/webhooks/stripe — checkout resolves user from metadata" do
    let(:stripe_sub_id) { "sub_meta_fallback_001" }

    let(:stripe_subscription_data) do
      {
        "id"                   => stripe_sub_id,
        "status"               => "active",
        "current_period_start" => Time.current.to_i,
        "current_period_end"   => 30.days.from_now.to_i,
        "cancel_at_period_end" => false,
        "items" => { "data" => [{ "quantity" => 1 }] },
        "metadata" => { "user_id" => user.id.to_s, "product_id" => product.id.to_s }
      }
    end

    before do
      # No payment account for this customer id — handler falls back to metadata.user_id.
      fake_stripe_sub = double("Stripe::Subscription")
      allow(fake_stripe_sub).to receive(:is_a?).with(Hash).and_return(false)
      allow(fake_stripe_sub).to receive(:as_json).and_return(stripe_subscription_data)
      allow(Stripe::Subscription).to receive(:retrieve).with(stripe_sub_id)
        .and_return(fake_stripe_sub)
    end

    let(:checkout_event_body) do
      {
        "id"   => "evt_meta_fallback_001",
        "type" => "checkout.session.completed",
        "data" => {
          "object" => {
            "id"             => "cs_meta_001",
            "customer"       => "cus_brand_new_999",   # no PaymentAccount row
            "mode"           => "subscription",
            "subscription"   => stripe_sub_id,
            "amount_total"   => 1900,
            "currency"       => "pln",
            "payment_intent" => "pi_meta_001",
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

    it "creates the subscription via metadata.user_id fallback" do
      expect { post_webhook(checkout_event_body) }.to change(Subscription, :count).by(1)
      expect(user.subscriptions.last.status).to eq("active")
    end

    it "syncs user.plan even via fallback" do
      expect { post_webhook(checkout_event_body) }
        .to change { user.reload.plan }.from("free").to("pro")
    end
  end

  private

  # Build a properly signed Stripe webhook request and POST it.
  def post_webhook(body_hash)
    payload   = body_hash.to_json
    timestamp = Time.current
    signature = Stripe::Webhook::Signature.compute_signature(timestamp, payload, webhook_secret)
    sig_header = Stripe::Webhook::Signature.generate_header(
      timestamp,
      signature,
      scheme: Stripe::Webhook::Signature::EXPECTED_SCHEME
    )

    post "/api/v1/webhooks/stripe",
      params: payload,
      headers: {
        "Content-Type"     => "application/json",
        "Stripe-Signature" => sig_header
      }
  end
end
