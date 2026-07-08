require 'rails_helper'

RSpec.describe Product, type: :model do
  describe "validations" do
    subject(:product) { build(:product) }

    it "is valid with valid attributes" do
      expect(product).to be_valid
    end

    it "requires name" do
      product.name = nil
      expect(product).not_to be_valid
      expect(product.errors[:name]).to be_present
    end

    it "requires plan_key" do
      product.plan_key = nil
      expect(product).not_to be_valid
    end

    it "rejects unknown plan_key" do
      product.plan_key = "enterprise"
      expect(product).not_to be_valid
    end

    it "accepts valid plan_keys" do
      %w[free pro business].each do |key|
        product.plan_key = key
        expect(product).to be_valid, "expected #{key} to be valid"
      end
    end

    it "requires interval" do
      product.interval = nil
      expect(product).not_to be_valid
    end

    it "rejects unknown intervals" do
      product.interval = "weekly"
      expect(product).not_to be_valid
    end

    it "accepts valid intervals" do
      %w[month year].each do |i|
        product.interval = i
        expect(product).to be_valid, "expected #{i} to be valid"
      end
    end

    it "requires amount_cents" do
      product.amount_cents = nil
      expect(product).not_to be_valid
    end

    it "rejects negative amount_cents" do
      product.amount_cents = -1
      expect(product).not_to be_valid
    end

    it "allows zero amount_cents" do
      product.amount_cents = 0
      expect(product).to be_valid
    end

    it "requires currency" do
      product.currency = nil
      expect(product).not_to be_valid
    end

    it "rejects unknown currencies" do
      product.currency = "GBP"
      expect(product).not_to be_valid
    end

    it "accepts valid currencies" do
      %w[PLN USD EUR].each do |c|
        product.currency = c
        expect(product).to be_valid, "expected #{c} to be valid"
      end
    end

    it "enforces unique plan_key + interval combination at the database level" do
      create(:product, plan_key: "pro", interval: "month", name: "Original Pro Monthly")
      duplicate = build(:product, plan_key: "pro", interval: "month", name: "Duplicate Pro Monthly")
      # No AR-level uniqueness validator — the DB unique index enforces this.
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  describe "associations" do
    it "has many orders" do
      product = create(:product, :pro_monthly)
      user    = create(:user)
      order   = create(:order, product: product, user: user)
      expect(product.orders).to include(order)
    end

    it "has many subscriptions" do
      product      = create(:product, :pro_monthly)
      user         = create(:user)
      subscription = create(:subscription, product: product, user: user)
      expect(product.subscriptions).to include(subscription)
    end
  end

  describe ".for" do
    let!(:pro_monthly) { create(:product, plan_key: "pro", interval: "month") }
    let!(:pro_yearly)  { create(:product, plan_key: "pro", interval: "year") }

    it "finds a product by plan_key and interval" do
      expect(Product.for("pro", "month")).to eq(pro_monthly)
      expect(Product.for("pro", "year")).to eq(pro_yearly)
    end

    it "returns nil when no matching product exists" do
      expect(Product.for("business", "month")).to be_nil
    end
  end

  describe ".active scope" do
    let!(:active_product)   { create(:product) }
    let!(:inactive_product) { create(:product, :inactive, plan_key: "business", interval: "month") }

    it "includes only active products" do
      expect(Product.active).to include(active_product)
      expect(Product.active).not_to include(inactive_product)
    end
  end

  describe "#to_stripe_line_item" do
    subject(:line_item) { product.to_stripe_line_item }

    let(:product) do
      build(:product,
        name: "Pro Monthly",
        description: "All pro features",
        plan_key: "pro",
        interval: "month",
        amount_cents: 1900,
        currency: "PLN")
    end

    it "returns a hash with the expected structure" do
      expect(line_item).to eq({
        price_data: {
          currency: "pln",
          unit_amount: 1900,
          recurring: {
            interval: "month"
          },
          product_data: {
            name: "Pro Monthly",
            description: "All pro features"
          }
        },
        quantity: 1
      })
    end

    it "downcases the currency for Stripe" do
      expect(line_item[:price_data][:currency]).to eq("pln")
    end

    it "sets quantity to 1" do
      expect(line_item[:quantity]).to eq(1)
    end

    it "includes the recurring interval" do
      expect(line_item[:price_data][:recurring][:interval]).to eq("month")
    end

    context "with yearly interval" do
      let(:product) { build(:product, interval: "year", plan_key: "pro", amount_cents: 19000) }

      it "sets interval to year" do
        expect(line_item[:price_data][:recurring][:interval]).to eq("year")
      end
    end

    context "with nil description" do
      let(:product) { build(:product, description: nil) }

      it "includes nil description in product_data" do
        expect(line_item[:price_data][:product_data][:description]).to be_nil
      end
    end

    context "with USD currency" do
      let(:product) { build(:product, currency: "USD") }

      it "lowercases to usd" do
        expect(line_item[:price_data][:currency]).to eq("usd")
      end
    end
  end

  describe "#amount_in_currency" do
    it "converts cents to currency units" do
      product = build(:product, amount_cents: 1900)
      expect(product.amount_in_currency).to eq(19.0)
    end
  end
end
