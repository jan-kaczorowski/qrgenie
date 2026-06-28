require "rails_helper"

RSpec.describe QrPayloadEncoder do
  let(:content) do
    {
      "payee" => "Northbridge Studio",
      "iban" => "PL61109010140000071219814321",
      "amount" => "128.00",
      "reference" => "FV 2025-0418"
    }
  end

  describe ".zbp_payment (Polish ZBP 2D format)" do
    subject(:out) { described_class.zbp_payment(content) }

    it "emits 9 pipe-delimited fields" do
      expect(out.split("|", -1).length).to eq(9)
    end

    it "matches the reference ZBP output shape" do
      expect(out).to eq("|PL|61109010140000071219814321|012800|Northbridge Studio|FV 2025-0418|||")
    end

    it "strips the country prefix to the 26-digit NRB" do
      f = out.split("|", -1)
      expect(f[1]).to eq("PL")
      expect(f[2]).to eq("61109010140000071219814321")
      expect(f[2].length).to eq(26)
    end

    it "encodes amount as zero-padded grosze and 0 means payer-enters" do
      expect(described_class.zbp_payment(content.merge("amount" => "128.00")).split("|", -1)[3]).to eq("012800")
      expect(described_class.zbp_payment(content.merge("amount" => "0")).split("|", -1)[3]).to eq("000000")
    end

    it "truncates name to 20 and title to 32 chars" do
      f = described_class.zbp_payment(content.merge("payee" => "A" * 40, "reference" => "B" * 50)).split("|", -1)
      expect(f[4].length).to eq(20)
      expect(f[5].length).to eq(32)
    end

    it "keeps NIP empty for individuals, digits-only when supplied" do
      expect(out.split("|", -1)[0]).to eq("")
      expect(described_class.zbp_payment(content.merge("nip" => "123-456-78-90")).split("|", -1)[0]).to eq("1234567890")
    end
  end

  describe ".epc_payment (SEPA EPC069-12)" do
    it "emits the BCD header with EUR amount and IBAN" do
      out = described_class.epc_payment(content.merge("iban" => "DE89370400440532013000"))
      lines = out.split("\n")
      expect(lines[0]).to eq("BCD")
      expect(lines[3]).to eq("SCT")
      expect(out).to include("EUR128.00")
      expect(out).to include("DE89370400440532013000")
    end
  end

  describe ".encode payment selection is region-aware" do
    it "uses ZBP when region is PL" do
      allow(Rails.application.config.x).to receive(:region).and_return("PL")
      expect(described_class.encode("payment", content)).to start_with("|PL|")
    end

    it "uses EPC when region is EU" do
      allow(Rails.application.config.x).to receive(:region).and_return("EU")
      expect(described_class.encode("payment", content)).to start_with("BCD\n")
    end
  end
end
