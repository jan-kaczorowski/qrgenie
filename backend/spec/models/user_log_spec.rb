# frozen_string_literal: true

require "rails_helper"

RSpec.describe UserLog, type: :model do
  let(:user) { create(:user) }

  describe "associations & validations" do
    it "belongs to a user" do
      expect(described_class.reflect_on_association(:user).macro).to eq(:belongs_to)
    end

    it "requires an action" do
      log = described_class.new(user: user, action: nil)
      expect(log).not_to be_valid
      expect(log.errors[:action]).to be_present
    end

    it "defaults data to an empty hash" do
      log = described_class.create!(user: user, action: "x")
      expect(log.data).to eq({})
    end
  end

  describe ".record" do
    it "creates a log row and returns it" do
      expect {
        @log = described_class.record(user, "subscription.created", { plan: "pro" })
      }.to change(described_class, :count).by(1)

      expect(@log).to be_a(described_class)
      expect(@log.action).to eq("subscription.created")
      expect(@log.data).to eq({ "plan" => "pro" })
      expect(@log.user).to eq(user)
    end

    it "tolerates a nil data argument" do
      log = described_class.record(user, "x", nil)
      expect(log.data).to eq({})
    end

    it "returns nil and creates nothing when the user is nil" do
      expect {
        expect(described_class.record(nil, "x")).to be_nil
      }.not_to change(described_class, :count)
    end

    it "is best-effort: swallows persistence errors and returns nil" do
      allow(described_class).to receive(:create!).and_raise(ActiveRecord::RecordInvalid.new(described_class.new))
      expect(Rails.logger).to receive(:error).with(/\[UserLog\]/)

      expect {
        expect(described_class.record(user, "boom")).to be_nil
      }.not_to raise_error
    end
  end

  describe "User#user_logs" do
    it "is destroyed with the user" do
      described_class.record(user, "x")
      expect { user.destroy }.to change(described_class, :count).by(-1)
    end
  end
end
