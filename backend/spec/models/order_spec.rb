require 'rails_helper'

RSpec.describe Order, type: :model do
  describe "validations" do
    subject(:order) { build(:order) }

    it "is valid with valid attributes" do
      expect(order).to be_valid
    end

    it "requires order_type" do
      order.order_type = nil
      expect(order).not_to be_valid
    end

    it "rejects unknown order_type" do
      order.order_type = "gift"
      expect(order).not_to be_valid
    end

    it "accepts valid order_types" do
      %w[one_time top_up subscription].each do |t|
        order.order_type = t
        expect(order).to be_valid, "expected #{t} to be valid"
      end
    end

    it "requires amount_cents" do
      order.amount_cents = nil
      expect(order).not_to be_valid
    end

    it "rejects negative amount_cents" do
      order.amount_cents = -1
      expect(order).not_to be_valid
    end

    it "allows zero amount_cents" do
      order.amount_cents = 0
      expect(order).to be_valid
    end

    it "requires status" do
      order.status = nil
      expect(order).not_to be_valid
    end

    it "rejects unknown status" do
      order.status = "processing"
      expect(order).not_to be_valid
    end

    it "accepts valid statuses" do
      %w[pending succeeded failed refunded].each do |s|
        order.status = s
        expect(order).to be_valid, "expected #{s} to be valid"
      end
    end

    it "requires currency" do
      order.currency = nil
      expect(order).not_to be_valid
    end
  end

  describe "associations" do
    it "belongs to user" do
      order = create(:order)
      expect(order.user).to be_a(User)
    end

    it "belongs to product" do
      order = create(:order)
      expect(order.product).to be_a(Product)
    end
  end

  describe "scopes" do
    # Share a single product across orders to avoid the unique (plan_key, interval) constraint.
    let!(:shared_product) { create(:product, :pro_monthly) }
    let!(:pending_order)   { create(:order, status: "pending",   product: shared_product) }
    let!(:succeeded_order) { create(:order, :succeeded,          product: shared_product) }
    let!(:failed_order)    { create(:order, :failed,             product: shared_product) }

    describe ".succeeded" do
      it "returns only succeeded orders" do
        expect(Order.succeeded).to include(succeeded_order)
        expect(Order.succeeded).not_to include(pending_order, failed_order)
      end
    end

    describe ".pending" do
      it "returns only pending orders" do
        expect(Order.pending).to include(pending_order)
        expect(Order.pending).not_to include(succeeded_order, failed_order)
      end
    end
  end

  describe "#amount_in_currency" do
    it "converts cents to currency units" do
      order = build(:order, amount_cents: 1900)
      expect(order.amount_in_currency).to eq(19.0)
    end
  end
end
