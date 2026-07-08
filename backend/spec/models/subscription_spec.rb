require 'rails_helper'

RSpec.describe Subscription, type: :model do
  describe "validations" do
    subject(:subscription) { build(:subscription) }

    it "is valid with valid attributes" do
      expect(subscription).to be_valid
    end

    it "requires external_id" do
      subscription.external_id = nil
      expect(subscription).not_to be_valid
    end

    it "enforces uniqueness of external_id" do
      create(:subscription, external_id: "sub_unique_123")
      duplicate = build(:subscription, external_id: "sub_unique_123")
      expect(duplicate).not_to be_valid
    end

    it "requires status" do
      subscription.status = nil
      expect(subscription).not_to be_valid
    end

    it "rejects unknown status" do
      subscription.status = "expired"
      expect(subscription).not_to be_valid
    end

    it "accepts all valid statuses" do
      %w[active canceled past_due unpaid trialing incomplete].each do |s|
        subscription.status = s
        expect(subscription).to be_valid, "expected #{s} to be valid"
      end
    end
  end

  describe "associations" do
    it "belongs to user" do
      sub = create(:subscription)
      expect(sub.user).to be_a(User)
    end

    it "belongs to product (optional)" do
      sub = create(:subscription, product: nil)
      expect(sub).to be_valid
      expect(sub.product).to be_nil
    end
  end

  describe "scopes" do
    # Share a product so consecutive creates don't hit the unique (plan_key, interval) constraint.
    let!(:shared_product) { create(:product, :pro_monthly) }
    let!(:active_sub)    { create(:subscription, :active,   product: shared_product) }
    let!(:trialing_sub)  { create(:subscription, :trialing, product: shared_product) }
    let!(:canceled_sub)  { create(:subscription, :canceled, product: shared_product) }
    let!(:past_due_sub)  { create(:subscription, :past_due, product: shared_product) }

    describe ".active" do
      it "includes active and trialing subscriptions" do
        expect(Subscription.active).to include(active_sub, trialing_sub)
      end

      it "excludes canceled and past_due subscriptions" do
        expect(Subscription.active).not_to include(canceled_sub, past_due_sub)
      end
    end
  end

  describe "#active?" do
    it "returns true for active status" do
      expect(build(:subscription, :active).active?).to be true
    end

    it "returns true for trialing status" do
      expect(build(:subscription, :trialing).active?).to be true
    end

    it "returns false for canceled status" do
      expect(build(:subscription, :canceled).active?).to be false
    end

    it "returns false for past_due status" do
      expect(build(:subscription, :past_due).active?).to be false
    end
  end

  describe "#canceled?" do
    it "returns true for canceled status" do
      expect(build(:subscription, :canceled).canceled?).to be true
    end

    it "returns false for active status" do
      expect(build(:subscription, :active).canceled?).to be false
    end
  end
end
