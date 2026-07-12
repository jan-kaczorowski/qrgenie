# frozen_string_literal: true

# InvoicingJob
# ============
# Calls WfirmaService to issue a VAT invoice for a succeeded order, then
# persists the wFirma invoice_id and accounting_svc_company_id on the order
# and attaches the downloaded PDF via Active Storage.
#
# Idempotency:
#   The job uses order.with_lock to serialise concurrent executions (e.g. two
#   Solid Queue workers picking up duplicate enqueues).  invoice_id presence is
#   re-checked INSIDE the lock so the check-then-update is atomic at the DB
#   row level.
#
# ⚠️  RESIDUAL RACE [VERIFY-in-sandbox]:
#   A crash after WfirmaService returns a successful invoice_id but BEFORE
#   order.update! commits leaves invoice_id blank.  On retry, a second wFirma
#   invoice would be created (duplicate).  Fully closing this requires either:
#     (a) wFirma-side idempotency key support (preferred — confirm with API docs)
#     (b) dedup on invoice series number/date matching in post-processing
#   Until confirmed and implemented, treat as an accepted known risk that must
#   be verified and resolved in the wFirma sandbox before production traffic.
class InvoicingJob < ApplicationJob
  queue_as :default

  def perform(order_id)
    unless invoicing_enabled?
      Rails.logger.info "[InvoicingJob] wFirma credentials absent; skipping order #{order_id}"
      return
    end

    order = Order.find_by(id: order_id)
    unless order
      Rails.logger.warn "[InvoicingJob] Order #{order_id} not found; skipping"
      return
    end

    # Fast path: avoid acquiring the row lock if invoice already issued.
    return if order.invoice_id.present?

    order.with_lock do
      # Re-check inside the lock so two concurrent workers cannot both see
      # invoice_id blank and both call wFirma.
      next if order.invoice_id.present?

      svc    = WfirmaService.new
      result = svc.create_invoice(order)

      unless result[:success]
        Rails.logger.error "[InvoicingJob] wFirma create_invoice failed for order #{order_id}: #{result[:error]}"
        raise "wFirma invoice creation failed: #{result[:error]}"
      end

      order.update!(
        invoice_id:                result[:invoice_id],
        accounting_svc_company_id: result[:company_id]
      )

      # Best-effort PDF attach — do not block invoice_id commit on download failure.
      attach_invoice_pdf(order, result[:invoice_id], result[:company_id], svc)
    end
  end

  private

  # Guard matching the PaymentEventHandler kill-switch: only invoke wFirma
  # when all three credentials are present.  With any key absent (dev/test/
  # staging) no wFirma HTTP call is ever made.
  def invoicing_enabled?
    ENV["WFIRMA_ACCESS_KEY"].present? &&
      ENV["WFIRMA_SECRET_KEY"].present? &&
      ENV["WFIRMA_APP_KEY"].present?
  end

  def attach_invoice_pdf(order, invoice_id, company_id, svc)
    pdf_result = svc.download_invoice(invoice_id, company_id)
    unless pdf_result[:success]
      Rails.logger.warn "[InvoicingJob] PDF download failed for order #{order.id}: #{pdf_result[:error]}"
      return
    end

    order.document.attach(
      io:           StringIO.new(pdf_result[:pdf_content]),
      filename:     "invoice_#{invoice_id}.pdf",
      content_type: "application/pdf"
    )
  rescue StandardError => e
    Rails.logger.error "[InvoicingJob] PDF attach failed for order #{order.id}: #{e.message}"
    # Non-fatal: invoice_id is already persisted; PDF can be re-fetched later.
  end
end
