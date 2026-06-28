require 'rails_helper'

RSpec.describe "Runtime i18n", type: :request do
  let!(:user) { create(:user) }

  describe "per-page language on landing pages" do
    context "with language: 'pl'" do
      let!(:lp_pl_vcard) do
        create(:landing_page, user: user, template: "vcard", language: "pl",
               title: "Karta kontaktowa",
               data: { name: "Anna Kowalska", phone: "+48600000001", email: "anna@example.com" })
      end

      it "renders vcard chrome in Polish (Zapisz kontakt)" do
        get "/p/#{lp_pl_vcard.slug}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Zapisz kontakt")
        expect(response.body).to include("Anna Kowalska")
      end

      let!(:lp_pl_pdf) do
        create(:landing_page, user: user, template: "pdf", language: "pl",
               title: "Mój dokument",
               data: { description: "Opis dokumentu" })
      end

      before do
        lp_pl_pdf.file.attach(
          io: File.open(Rails.root.join("spec/fixtures/files/sample.pdf")),
          filename: "sample.pdf",
          content_type: "application/pdf"
        )
      end

      it "renders pdf chrome in Polish (Pobierz PDF)" do
        get "/p/#{lp_pl_pdf.slug}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Pobierz PDF")
        expect(response.body).to include("Otwórz w przeglądarce")
      end
    end

    context "with language: 'en'" do
      let!(:lp_en_vcard) do
        create(:landing_page, user: user, template: "vcard", language: "en",
               title: "My Card",
               data: { name: "Bob Smith", phone: "+48600000002", email: "bob@example.com" })
      end

      it "renders vcard chrome in English (Save Contact)" do
        get "/p/#{lp_en_vcard.slug}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Save Contact")
        expect(response.body).to include("Bob Smith")
      end

      let!(:lp_en_pdf) do
        create(:landing_page, user: user, template: "pdf", language: "en",
               title: "My Document",
               data: { description: "A document" })
      end

      before do
        lp_en_pdf.file.attach(
          io: File.open(Rails.root.join("spec/fixtures/files/sample.pdf")),
          filename: "sample.pdf",
          content_type: "application/pdf"
        )
      end

      it "renders pdf chrome in English (Download PDF)" do
        get "/p/#{lp_en_pdf.slug}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("Download PDF")
        expect(response.body).to include("Open in browser")
      end
    end

    context "with no language set (falls back to default locale)" do
      let!(:lp_default) do
        create(:landing_page, user: user, template: "vcard", language: nil,
               title: "Default Card",
               data: { name: "Charlie", phone: "+48600000003", email: "charlie@example.com" })
      end

      it "renders in the instance default locale (en)" do
        get "/p/#{lp_default.slug}"
        expect(response).to have_http_status(:ok)
        # default locale is 'en' in test env
        expect(response.body).to include("Save Contact")
      end
    end
  end

  describe "paused page localization via params[:lang]" do
    let!(:qr_paused) do
      create(:qr_code, user: user, mode: "dynamic", status: "paused", destination: nil)
    end

    it "renders paused page in English by default" do
      get "/r/#{qr_paused.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("This QR code is paused")
    end

    it "renders paused page in Polish when lang=pl param is given" do
      get "/r/#{qr_paused.slug}?lang=pl"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Ten kod QR jest wstrzymany")
    end

    it "ignores unknown lang param and falls back to default locale" do
      get "/r/#{qr_paused.slug}?lang=xx"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("This QR code is paused")
    end
  end
end
