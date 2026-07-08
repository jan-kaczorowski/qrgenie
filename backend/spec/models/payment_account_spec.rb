require 'rails_helper'

RSpec.describe PaymentAccount, type: :model do
  describe "validations" do
    subject(:account) { build(:payment_account) }

    it "is valid with valid attributes" do
      expect(account).to be_valid
    end

    it "requires provider" do
      account.provider = nil
      expect(account).not_to be_valid
    end

    it "rejects unknown providers" do
      account.provider = "paypal"
      expect(account).not_to be_valid
    end

    it "accepts stripe as provider" do
      account.provider = "stripe"
      expect(account).to be_valid
    end

    it "enforces uniqueness of provider scoped to user" do
      user = create(:user)
      create(:payment_account, user: user, provider: "stripe")
      duplicate = build(:payment_account, user: user, provider: "stripe")
      expect(duplicate).not_to be_valid
    end

    it "allows different users to have stripe accounts" do
      create(:payment_account, provider: "stripe")
      other = build(:payment_account, provider: "stripe")
      expect(other).to be_valid
    end
  end

  describe "associations" do
    it "belongs to user" do
      account = create(:payment_account)
      expect(account.user).to be_a(User)
    end
  end

  describe "scopes" do
    let!(:active_account)   { create(:payment_account) }
    let!(:inactive_account) { create(:payment_account, :inactive) }

    describe ".active" do
      it "returns only active accounts" do
        expect(PaymentAccount.active).to include(active_account)
        expect(PaymentAccount.active).not_to include(inactive_account)
      end
    end

    describe ".for_provider" do
      it "filters by provider" do
        expect(PaymentAccount.for_provider("stripe")).to include(active_account)
      end
    end
  end

  describe "#stripe_customer_id" do
    it "returns external_customer_id for stripe accounts" do
      account = build(:payment_account, provider: "stripe", external_customer_id: "cus_123")
      expect(account.stripe_customer_id).to eq("cus_123")
    end

    it "returns nil when the account is not for stripe" do
      # Bypass provider validation to test behavior
      account = build(:payment_account, provider: "stripe", external_customer_id: "cus_123")
      allow(account).to receive(:provider).and_return("other")
      expect(account.stripe_customer_id).to be_nil
    end
  end
end
