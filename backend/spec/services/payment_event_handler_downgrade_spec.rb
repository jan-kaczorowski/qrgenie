# frozen_string_literal: true

require "rails_helper"

# PaymentEventHandler — scheduled paid→paid downgrade tracking + UserLog audit.
#
# All Stripe network access is stubbed:
#   - Stripe::SubscriptionSchedule.retrieve → a construct_from'd fixture object.
# The handler's #normalise turns Stripe objects into plain Hashes via as_json,
# so schedule fixtures are built with Stripe::SubscriptionSchedule.construct_from.
RSpec.describe PaymentEventHandler, "scheduled downgrade + audit" do
  let(:user)     { create(:user, plan: "business") }
  let(:business) { create(:product, :business_monthly) }
  let(:pro)      { create(:product, :pro_monthly) }
  let!(:pa) do
    create(:payment_account, user: user, provider: "stripe",
           external_customer_id: "cus_dg_1")
  end

  let(:period_end) { 30.days.from_now.to_i }

  # Build a normalised Stripe event double (matches m2_invoicing_spec style).
  def build_stripe_event(type, data_hash)
    data_obj = instance_double("StripeObject", as_json: data_hash)
    data     = instance_double("StripeEventData", object: data_obj)
    instance_double("StripeEvent", type: type, data: data)
  end

  def subscription_event_data(overrides = {})
    {
      "id"                   => "sub_dg_1",
      "object"               => "subscription",
      "customer"             => pa.external_customer_id,
      "status"               => "active",
      "current_period_start" => 1.day.ago.to_i,
      "current_period_end"   => period_end,
      "cancel_at_period_end" => false,
      "schedule"             => nil,
      "items"                => { "data" => [ { "quantity" => 1 } ] },
      "metadata"             => { "product_id" => business.id.to_s }
    }.merge(overrides)
  end

  # A schedule whose upcoming phase targets `pro` (product_id in the phase item
  # metadata — matches how PaymentService.schedule_downgrade builds phases).
  def schedule_fixture(status: "active", target_product: nil)
    target_product ||= pro
    Stripe::SubscriptionSchedule.construct_from(
      id: "sub_sched_1",
      object: "subscription_schedule",
      status: status,
      subscription: "sub_dg_1",
      phases: [
        {
          start_date: 1.day.ago.to_i,
          end_date: period_end,
          items: [ { price: "price_current", quantity: 1 } ]
        },
        {
          start_date: period_end,
          items: [ { price_data: {}, quantity: 1, metadata: { product_id: target_product.id.to_s } } ]
        }
      ]
    )
  end

  before do
    # Seed the existing business subscription row.
    create(:subscription, user: user, product: business,
           external_id: "sub_dg_1", status: "active",
           current_period_end: Time.at(period_end))
  end

  describe "customer.subscription.updated with a schedule attached" do
    it "sets pending_plan_key to the upcoming phase's plan and logs downgrade_scheduled" do
      allow(Stripe::SubscriptionSchedule).to receive(:retrieve)
        .with("sub_sched_1").and_return(schedule_fixture)

      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("schedule" => "sub_sched_1")
      )

      expect {
        PaymentEventHandler.new(event).handle
      }.to change { user.user_logs.where(action: "subscription.downgrade_scheduled").count }.by(1)

      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      expect(sub.pending_plan_key).to eq("pro")
      expect(sub.pending_plan_effective_at.to_i).to eq(period_end)

      log = user.user_logs.find_by(action: "subscription.downgrade_scheduled")
      expect(log.data["from_plan"]).to eq("business")
      expect(log.data["to_plan"]).to eq("pro")
    end

    it "does not set a pending plan when the upcoming phase matches the current plan" do
      allow(Stripe::SubscriptionSchedule).to receive(:retrieve)
        .with("sub_sched_1").and_return(schedule_fixture(target_product: business))

      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("schedule" => "sub_sched_1")
      )
      PaymentEventHandler.new(event).handle

      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      expect(sub.pending_plan_key).to be_nil
    end

    it "treats a failed schedule retrieve as no schedule (clears pending)" do
      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      sub.update!(pending_plan_key: "pro", pending_plan_effective_at: Time.at(period_end))

      allow(Stripe::SubscriptionSchedule).to receive(:retrieve)
        .and_raise(Stripe::StripeError.new("boom"))

      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("schedule" => "sub_sched_1")
      )
      PaymentEventHandler.new(event).handle

      expect(sub.reload.pending_plan_key).to be_nil
    end

    it "clears a previously-set pending plan when the subscription no longer has a schedule" do
      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      sub.update!(pending_plan_key: "pro", pending_plan_effective_at: Time.at(period_end))

      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("schedule" => nil)
      )

      expect {
        PaymentEventHandler.new(event).handle
      }.to change { user.user_logs.where(action: "subscription.downgrade_canceled").count }.by(1)

      expect(sub.reload.pending_plan_key).to be_nil
    end
  end

  describe "subscription_schedule.released" do
    it "clears the pending plan and logs downgrade_canceled" do
      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      sub.update!(pending_plan_key: "pro", pending_plan_effective_at: Time.at(period_end))

      event = build_stripe_event(
        "subscription_schedule.released",
        { "id" => "sub_sched_1", "object" => "subscription_schedule",
          "status" => "released", "subscription" => "sub_dg_1" }
      )

      expect {
        PaymentEventHandler.new(event).handle
      }.to change { user.user_logs.where(action: "subscription.downgrade_canceled").count }.by(1)

      expect(sub.reload.pending_plan_key).to be_nil
    end
  end

  describe "subscription_schedule.updated" do
    it "syncs pending plan from the schedule payload directly" do
      event = build_stripe_event(
        "subscription_schedule.updated",
        {
          "id" => "sub_sched_1", "object" => "subscription_schedule",
          "status" => "active", "subscription" => "sub_dg_1",
          "phases" => [
            { "start_date" => 1.day.ago.to_i, "end_date" => period_end,
              "items" => [ { "price" => "price_current" } ] },
            { "start_date" => period_end,
              "items" => [ { "metadata" => { "product_id" => pro.id.to_s } } ] }
          ]
        }
      )
      PaymentEventHandler.new(event).handle

      sub = user.subscriptions.find_by(external_id: "sub_dg_1")
      expect(sub.pending_plan_key).to eq("pro")
    end
  end

  describe "audit logging on ordinary transitions" do
    it "logs subscription.updated and plan.changed on a plan recompute" do
      # Move product to pro on the incoming event → plan should recompute pro.
      allow(Stripe::SubscriptionSchedule).to receive(:retrieve).and_return(nil)

      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("metadata" => { "product_id" => pro.id.to_s })
      )
      PaymentEventHandler.new(event).handle

      expect(user.user_logs.where(action: "subscription.updated")).to be_present
      changed = user.user_logs.find_by(action: "plan.changed")
      expect(changed.data).to eq({ "from" => "business", "to" => "pro" })
    end

    it "logs subscription.cancel_scheduled when cancel_at_period_end flips on" do
      event = build_stripe_event(
        "customer.subscription.updated",
        subscription_event_data("cancel_at_period_end" => true)
      )

      expect {
        PaymentEventHandler.new(event).handle
      }.to change { user.user_logs.where(action: "subscription.cancel_scheduled").count }.by(1)
    end
  end
end
