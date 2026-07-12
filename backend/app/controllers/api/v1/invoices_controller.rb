module Api
  module V1
    class InvoicesController < ApplicationController
      # GET /api/v1/invoices
      # Returns invoiced orders for the current user.
      # "Invoiced" means invoice_id is present (wFirma has processed the order).
      def index
        orders = current_user.orders
          .invoiced
          .order(created_at: :desc)

        render json: { data: orders.map { |o| serialize_invoice(o) } }
      end

      # GET /api/v1/invoices/:id/document
      # Streams the invoice PDF.  JWT-authed and scoped to current_user so the
      # raw Active Storage URL is never exposed to the client.
      def document
        order = current_user.orders.invoiced.find(params[:id])

        unless order.document.attached?
          return render_error(["Invoice document not available"], status: :not_found)
        end

        redirect_to rails_blob_url(order.document, disposition: "inline"),
                    allow_other_host: true
      end

      # GET /api/v1/invoices/:id/correction_document
      # Streams the correction (credit note) PDF, if present.
      def correction_document
        order = current_user.orders.invoiced.find(params[:id])

        unless order.correction_document.attached?
          return render_error(["Correction document not available"], status: :not_found)
        end

        redirect_to rails_blob_url(order.correction_document, disposition: "inline"),
                    allow_other_host: true
      end

      private

      def serialize_invoice(order)
        {
          id:                      order.id,
          order_id:                order.id,
          amount_cents:            order.amount_cents,
          currency:                order.currency,
          status:                  order.status,
          invoice_id:              order.invoice_id,
          document_url:            document_url_for(order),
          correction_document_url: correction_document_url_for(order),
          created_at:              order.created_at
        }
      end

      def document_url_for(order)
        return nil unless order.document.attached?

        document_api_v1_invoice_url(order)
      end

      def correction_document_url_for(order)
        return nil unless order.correction_document.attached?

        correction_document_api_v1_invoice_url(order)
      end
    end
  end
end
