require 'rails_helper'

RSpec.describe "Runtime Landing Pages", type: :request do
  let!(:user) { create(:user) }

  describe "GET /p/:slug (vcard template)" do
    let!(:lp) do
      create(:landing_page, user: user, template: "vcard",
             title: "Test Card",
             data: { name: "Alice", phone: "+48600000000", email: "alice@example.com" })
    end

    it "renders the vcard page with 200" do
      get "/p/#{lp.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Alice")
      expect(response.body).to include("Save Contact")
    end
  end

  describe "GET /p/:slug (menu template)" do
    let!(:lp) do
      create(:landing_page, user: user, template: "menu",
             title: "Test Menu",
             data: {
               restaurant: "Test Restaurant",
               hours: "9-21",
               sections: [
                 { name: "Starters", items: [{ name: "Soup", price: "12 PLN" }] }
               ]
             })
    end

    it "renders the menu page" do
      get "/p/#{lp.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Test Restaurant")
      expect(response.body).to include("Soup")
    end
  end

  describe "GET /p/:slug.vcf" do
    let!(:lp) do
      create(:landing_page, user: user, template: "vcard",
             data: { name: "Bob Smith", phone: "+48600111222", email: "bob@example.com" })
    end

    it "returns a vCard file" do
      get "/p/#{lp.slug}.vcf"
      expect(response).to have_http_status(:ok)
      expect(response.content_type).to include("text/vcard")
      expect(response.body).to include("BEGIN:VCARD")
      expect(response.body).to include("Bob Smith")
    end
  end

  describe "GET /p/:slug (unknown slug)" do
    it "returns 404" do
      get "/p/unknown0"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /p/:slug (pdf template with attached file)" do
    let!(:lp_pdf) do
      create(:landing_page, user: user, template: "pdf",
             title: "My Document",
             data: { description: "A sample document" })
    end

    before do
      # Attach a real PDF to test the Active Storage path in the view
      lp_pdf.file.attach(
        io: File.open(Rails.root.join("spec/fixtures/files/sample.pdf")),
        filename: "sample.pdf",
        content_type: "application/pdf"
      )
    end

    it "renders the pdf page and shows a download link" do
      get "/p/#{lp_pdf.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("My Document")
      expect(response.body).to include("Download PDF")
      expect(response.body).to include("rails/active_storage")
    end
  end

  describe "GET /p/:slug (payment template)" do
    let!(:lp) do
      create(:landing_page, user: user, template: "payment",
             title: "Pay Invoice",
             data: { payee: "Acme Corp", iban: "PL61109010140000071219814321", amount: "99.00", currency: "EUR", reference: "INV-001" })
    end

    it "renders the payment page" do
      get "/p/#{lp.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Acme Corp")
      expect(response.body).to include("PL61109010140000071219814321")
    end
  end

  describe "GET /p/:slug (event template)" do
    let!(:lp) do
      create(:landing_page, user: user, template: "event",
             title: "Big Event",
             data: { title: "Big Event", starts_at: "2025-06-14 19:00", location: "Warsaw" })
    end

    it "renders the event page" do
      get "/p/#{lp.slug}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Big Event")
      expect(response.body).to include("Warsaw")
    end
  end
end
