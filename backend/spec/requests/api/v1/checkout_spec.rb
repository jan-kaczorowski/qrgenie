require 'rails_helper'

RSpec.describe "Checkout API", type: :request do
  let!(:user)    { create(:user) }
  let!(:product) { create(:product, :pro_monthly) }

  before do
    # Stub Stripe API key so the gem doesn't complain about missing config.
    allow(Rails.application.config).to receive(:stripe).and_return(
      { secret_key: "sk_test_fake", webhook_secret: "whsec_test_fake" }
    )
    Stripe.api_key = "sk_test_fake"
  end

  # ── POST /api/v1/checkout ─────────────────────────────────────────────────

  describe "POST /api/v1/checkout" do
    context "without authentication" do
      it "returns 401" do
        post "/api/v1/checkout",
          headers: { "Content-Type" => "application/json" },
          params: { plan: "pro", interval: "month" }.to_json
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with a valid plan and interval" do
      let(:fake_checkout_url) { "https://checkout.stripe.com/pay/cs_test_abc123" }

      before do
        # Stub Stripe::Customer.create (PaymentService calls this for new users)
        fake_customer = double("Stripe::Customer", id: "cus_test_new")
        allow(Stripe::Customer).to receive(:create).and_return(fake_customer)

        # Stub Stripe::Checkout::Session.create to return an object with .url
        fake_session = double("Stripe::Checkout::Session", url: fake_checkout_url)
        allow(Stripe::Checkout::Session).to receive(:create).and_return(fake_session)
      end

      it "returns 200 with a url" do
        authed_post "/api/v1/checkout", user: user,
          params: { plan: "pro", interval: "month" }.to_json

        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body["url"]).to eq(fake_checkout_url)
      end

      it "passes the correct product's line_item to Stripe" do
        expect(Stripe::Checkout::Session).to receive(:create) do |params|
          expect(params[:line_items].first[:price_data][:recurring][:interval]).to eq("month")
          expect(params[:metadata][:plan_key]).to eq("pro")
          double("Stripe::Checkout::Session", url: fake_checkout_url)
        end

        authed_post "/api/v1/checkout", user: user,
          params: { plan: "pro", interval: "month" }.to_json
      end

      context "when the user already has a Stripe PaymentAccount" do
        before do
          create(:payment_account, user: user, external_customer_id: "cus_existing_123")
        end

        it "reuses the existing customer id" do
          expect(Stripe::Customer).not_to receive(:create)
          expect(Stripe::Checkout::Session).to receive(:create) do |params|
            expect(params[:customer]).to eq("cus_existing_123")
            double("Stripe::Checkout::Session", url: fake_checkout_url)
          end

          authed_post "/api/v1/checkout", user: user,
            params: { plan: "pro", interval: "month" }.to_json
        end
      end
    end

    context "when the plan/interval combination does not exist" do
      it "returns 404" do
        authed_post "/api/v1/checkout", user: user,
          params: { plan: "enterprise", interval: "month" }.to_json
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when the product is inactive" do
      before { product.update!(active: false) }

      it "returns 404 (no active product found for that plan/interval)" do
        # Product.active.find_by! raises RecordNotFound when the product is inactive
        authed_post "/api/v1/checkout", user: user,
          params: { plan: "pro", interval: "month" }.to_json
        expect(response).to have_http_status(:not_found)
      end
    end

    context "when Stripe raises an error" do
      before do
        fake_customer = double("Stripe::Customer", id: "cus_test_err")
        allow(Stripe::Customer).to receive(:create).and_return(fake_customer)
        allow(Stripe::Checkout::Session).to receive(:create)
          .and_raise(Stripe::StripeError.new("Stripe is down"))
      end

      it "returns 503" do
        authed_post "/api/v1/checkout", user: user,
          params: { plan: "pro", interval: "month" }.to_json
        expect(response).to have_http_status(:service_unavailable)
      end
    end
  end

  # ── GET /api/v1/billing ───────────────────────────────────────────────────

  describe "GET /api/v1/billing" do
    context "without authentication" do
      it "returns 401" do
        get "/api/v1/billing"
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "when the user has no active subscription" do
      it "returns plan and null subscription" do
        authed_get "/api/v1/billing", user: user
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body["plan"]).to eq("free")
        expect(body["subscription"]).to be_nil
      end
    end

    context "when the user has an active subscription" do
      let!(:sub) do
        create(:subscription, :active, user: user, product: product,
          current_period_start: Time.current,
          current_period_end: 1.month.from_now)
      end

      it "returns plan and full subscription shape" do
        authed_get "/api/v1/billing", user: user
        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body["plan"]).to eq("free")   # user.plan not auto-synced in this test
        sub_data = body["subscription"]
        expect(sub_data).not_to be_nil
        expect(sub_data["id"]).to eq(sub.id)
        expect(sub_data["status"]).to eq("active")
        expect(sub_data["external_id"]).to eq(sub.external_id)
        expect(sub_data).to have_key("current_period_start")
        expect(sub_data).to have_key("current_period_end")
        expect(sub_data["cancel_at_period_end"]).to eq(false)
        expect(sub_data["quantity"]).to eq(1)
        # Nested product shape
        expect(sub_data["product"]).to eq(
          "name"     => product.name,
          "plan_key" => "pro",
          "interval" => "month"
        )
      end
    end

    context "when the subscription has no product (product nil)" do
      let!(:sub) { create(:subscription, :active, user: user, product: nil) }

      it "returns null product inside the subscription" do
        authed_get "/api/v1/billing", user: user
        body = JSON.parse(response.body)
        expect(body["subscription"]["product"]).to be_nil
      end
    end

    context "when the user has a trialing subscription" do
      let!(:sub) { create(:subscription, :trialing, user: user, product: product) }

      it "includes the trialing subscription" do
        authed_get "/api/v1/billing", user: user
        body = JSON.parse(response.body)
        expect(body["subscription"]["status"]).to eq("trialing")
      end
    end

    context "when the user has a canceled subscription (not active)" do
      before { create(:subscription, :canceled, user: user, product: product) }

      it "returns nil subscription" do
        authed_get "/api/v1/billing", user: user
        body = JSON.parse(response.body)
        expect(body["subscription"]).to be_nil
      end
    end

    context "with a scheduled paid→paid downgrade" do
      let!(:sub) do
        create(:subscription, :active, user: user, product: product,
          pending_plan_key: "free", pending_plan_effective_at: 1.month.from_now)
      end

      it "serializes pending_plan_key + effective_at" do
        authed_get "/api/v1/billing", user: user
        sub_data = JSON.parse(response.body)["subscription"]
        expect(sub_data["pending_plan_key"]).to eq("free")
        expect(sub_data).to have_key("pending_plan_effective_at")
        expect(sub_data["pending_plan_effective_at"]).to be_present
      end
    end
  end

  # ── POST /api/v1/billing/change_plan ──────────────────────────────────────

  describe "POST /api/v1/billing/change_plan" do
    let!(:business) { create(:product, :business_monthly) }
    let!(:pa) { create(:payment_account, user: user, external_customer_id: "cus_cp_1") }
    let!(:sub) do
      create(:subscription, :active, user: user, product: business,
        external_id: "sub_cp_1", current_period_end: 1.month.from_now)
    end

    before { user.update!(plan: "business") }

    context "when the target is a higher tier (upgrade)" do
      before do
        allow(Stripe::Checkout::Session).to receive(:create)
          .and_return(double(url: "https://checkout.stripe.com/pay/cs_up"))
        # downgrade from business — flip user to pro so business is an upgrade
        user.update!(plan: "pro")
        sub.update!(product: product) # pro
      end

      it "returns an immediate checkout action + url (no schedule)" do
        expect(Stripe::SubscriptionSchedule).not_to receive(:create)
        authed_post "/api/v1/billing/change_plan", user: user,
          params: { plan: "business", interval: "month" }.to_json

        expect(response).to have_http_status(:ok)
        body = JSON.parse(response.body)
        expect(body["action"]).to eq("checkout")
        expect(body["url"]).to eq("https://checkout.stripe.com/pay/cs_up")
      end
    end

    context "when the target is a lower PAID tier (downgrade)" do
      let(:fake_schedule) do
        double(
          "Stripe::SubscriptionSchedule",
          id: "sub_sched_cp",
          phases: [ double(start_date: 1.day.ago.to_i,
                           items: [ double(price: "price_biz", quantity: 1) ]) ]
        )
      end

      before do
        # No pre-existing schedule on the live subscription.
        allow(Stripe::Subscription).to receive(:retrieve)
          .and_return(double("Stripe::Subscription", schedule: nil,
                             current_period_end: 1.month.from_now.to_i))
        allow(Stripe::SubscriptionSchedule).to receive(:create).and_return(fake_schedule)
        allow(Stripe::SubscriptionSchedule).to receive(:update).and_return(fake_schedule)
        # Target-plan Price minted for the schedule's upcoming phase.
        allow(Stripe::Price).to receive(:create).and_return(double(id: "price_pro"))
      end

      it "creates a subscription schedule and returns action=scheduled" do
        expect(Stripe::SubscriptionSchedule).to receive(:create)
          .with(from_subscription: "sub_cp_1").and_return(fake_schedule)
        expect(Stripe::SubscriptionSchedule).to receive(:update)

        expect {
          authed_post "/api/v1/billing/change_plan", user: user,
            params: { plan: "pro", interval: "month" }.to_json
        }.to change { user.user_logs.where(action: "subscription.downgrade_scheduled").count }.by(1)

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["action"]).to eq("scheduled")
      end
    end

    context "when the target is Free (downgrade to free)" do
      before do
        create(:product, :pro_yearly) # noise
        allow(Stripe::BillingPortal::Session).to receive(:create)
          .and_return(double(url: "https://billing.stripe.com/portal"))
      end

      let!(:free_product) { create(:product, plan_key: "free", interval: "month", amount_cents: 0) }

      it "returns a portal action instead of scheduling" do
        expect(Stripe::SubscriptionSchedule).not_to receive(:create)
        authed_post "/api/v1/billing/change_plan", user: user,
          params: { plan: "free", interval: "month" }.to_json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["action"]).to eq("portal")
      end
    end

    context "when the target equals the current plan" do
      it "returns 422" do
        authed_post "/api/v1/billing/change_plan", user: user,
          params: { plan: "business", interval: "month" }.to_json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "without authentication" do
      it "returns 401" do
        post "/api/v1/billing/change_plan",
          headers: { "Content-Type" => "application/json" },
          params: { plan: "pro", interval: "month" }.to_json
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  # ── POST /api/v1/billing/cancel_downgrade ─────────────────────────────────

  describe "POST /api/v1/billing/cancel_downgrade" do
    let!(:business) { create(:product, :business_monthly) }
    let!(:pa) { create(:payment_account, user: user, external_customer_id: "cus_cd_1") }
    let!(:sub) do
      create(:subscription, :active, user: user, product: business,
        external_id: "sub_cd_1",
        pending_plan_key: "pro", pending_plan_effective_at: 1.month.from_now)
    end

    before do
      allow(Stripe::Subscription).to receive(:retrieve)
        .and_return(double("Stripe::Subscription", schedule: "sub_sched_cd"))
      allow(Stripe::SubscriptionSchedule).to receive(:release).and_return(double(id: "sub_sched_cd"))
    end

    it "releases the schedule, clears pending_plan_key, and logs downgrade_canceled" do
      expect(Stripe::SubscriptionSchedule).to receive(:release).with("sub_sched_cd")

      expect {
        authed_post "/api/v1/billing/cancel_downgrade", user: user,
          params: {}.to_json
      }.to change { user.user_logs.where(action: "subscription.downgrade_canceled").count }.by(1)

      expect(response).to have_http_status(:ok)
      expect(sub.reload.pending_plan_key).to be_nil
      body = JSON.parse(response.body)
      expect(body["subscription"]["pending_plan_key"]).to be_nil
    end

    context "with no active subscription" do
      before { sub.update!(status: "canceled") }

      it "returns 422" do
        authed_post "/api/v1/billing/cancel_downgrade", user: user, params: {}.to_json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end
end
