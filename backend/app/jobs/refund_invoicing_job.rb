# frozen_string_literal: true

# RefundInvoicingJob
# ==================
# Calls WfirmaService to issue a correction invoice (faktura korygująca) for
# a refunded order, then persists the correction_invoice_id.
#
# Idempotency:
#   Uses order.with_lock; correction_invoice_id presence is re-checked INSIDE
#   the lock so two concurrent workers cannot both create a correction invoice.
#
# Backoff:
#   If the original InvoicingJob has not yet committed invoice_id (race between
#   charge.refunded arriving before checkout.session.completed is fully
#   processed), the job re-enqueues itself with BACKOFF_WAIT delay up to
#   MAX_BACKOFF_ATTEMPTS times before giving up.
#
# ⚠️  RESIDUAL RACE [VERIFY-in-sandbox]:
#   A crash after WfirmaService returns a successful correction_invoice_id but
#   BEFORE order.update! commits leaves correction_invoice_id blank.  On retry,
#   a second correction invoice would be created.  Same mitigation path as
#   InvoicingJob — requires wFirma-side idempotency key or dedup before
#   production traffic.  Verify in the wFirma sandbox before enabling.
class RefundInvoicingJob < ApplicationJob
  queue_as :default

  # Sized to cover InvoicingJob's full retry envelope (retry_on ...
  # attempts: 3 with polynomial backoff) plus queue latency, so a refund that
  # arrives in the narrow window before the original invoice lands is not
  # abandoned prematurely.  12 × 5 min = 1 hour of patience before giving up.
  BACKOFF_WAIT         = 5.minutes
  MAX_BACKOFF_ATTEMPTS = 12

  def perform(order_id, payment_intent_id, backoff_attempt: 0)
    unless invoicing_enabled?
      Rails.logger.info "[RefundInvoicingJob] wFirma credentials absent; skipping"
      return
    end

    order = find_order(order_id, payment_intent_id)
    unless order
      Rails.logger.warn "[RefundInvoicingJob] No order found for id=#{order_id.inspect} / pi=#{payment_intent_id.inspect}; skipping"
      return
    end

    # If InvoicingJob hasn't run yet, the original invoice_id won't exist.
    # Back off and retry rather than failing — InvoicingJob may be in-flight.
    unless order.invoice_id.present?
      if backoff_attempt < MAX_BACKOFF_ATTEMPTS
        Rails.logger.info "[RefundInvoicingJob] invoice_id blank for order #{order.id}; backing off (attempt #{backoff_attempt})"
        self.class.set(wait: BACKOFF_WAIT).perform_later(
          order_id, payment_intent_id,
          backoff_attempt: backoff_attempt + 1
        )
      else
        Rails.logger.error "[RefundInvoicingJob] invoice_id still blank after #{MAX_BACKOFF_ATTEMPTS} attempts for order #{order.id}; giving up"
      end
      return
    end

    # Fast path: avoid acquiring the row lock if correction already issued.
    return if order.correction_invoice_id.present?

    order.with_lock do
      # Re-check inside the lock so two concurrent workers cannot both see
      # correction_invoice_id blank and both call wFirma.
      next if order.correction_invoice_id.present?

      svc    = WfirmaService.new
      result = svc.create_correction_invoice(order, order.refunded_amount_cents)

      unless result[:success]
        Rails.logger.error "[RefundInvoicingJob] wFirma create_correction_invoice failed for order #{order.id}: #{result[:error]}"
        raise "wFirma correction invoice creation failed: #{result[:error]}"
      end

      order.update!(correction_invoice_id: result[:correction_invoice_id])

      # Best-effort PDF attach for the correction document.
      attach_correction_pdf(order, result[:correction_invoice_id], result[:company_id], svc)
    end
  end

  private

  # Guard matching the PaymentEventHandler kill-switch: only invoke wFirma
  # when all three credentials are present.
  def invoicing_enabled?
    ENV["WFIRMA_ACCESS_KEY"].present? &&
      ENV["WFIRMA_SECRET_KEY"].present? &&
      ENV["WFIRMA_APP_KEY"].present?
  end

  def find_order(order_id, payment_intent_id)
    return Order.find_by(id: order_id) if order_id.present?
    return Order.find_by(stripe_payment_intent_id: payment_intent_id) if payment_intent_id.present?

    nil
  end

  def attach_correction_pdf(order, correction_invoice_id, company_id, svc)
    pdf_result = svc.download_invoice(correction_invoice_id, company_id)
    unless pdf_result[:success]
      Rails.logger.warn "[RefundInvoicingJob] Correction PDF download failed for order #{order.id}: #{pdf_result[:error]}"
      return
    end

    order.correction_document.attach(
      io:           StringIO.new(pdf_result[:pdf_content]),
      filename:     "correction_#{correction_invoice_id}.pdf",
      content_type: "application/pdf"
    )
  rescue StandardError => e
    Rails.logger.error "[RefundInvoicingJob] Correction PDF attach failed for order #{order.id}: #{e.message}"
    # Non-fatal: correction_invoice_id is already persisted.
  end
end
