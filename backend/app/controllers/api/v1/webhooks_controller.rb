module Api
  module V1
    class WebhooksController < ApplicationController
      # Webhooks come from Stripe, not from an authenticated user session.
      skip_before_action :authenticate_user!

      # Maximum raw-body size stored in audit rows for events that fail signature
      # verification or JSON parsing — guards against huge/malicious payloads in DB.
      FAILED_PAYLOAD_CAP = 2_048 # bytes

      # POST /api/v1/webhooks/stripe
      def stripe
        payload    = request.body.read
        sig_header = request.env["HTTP_STRIPE_SIGNATURE"]

        event = begin
          Stripe::Webhook.construct_event(
            payload, sig_header, Rails.application.config.stripe[:webhook_secret]
          )
        rescue JSON::ParserError => e
          log_webhook_error("Invalid JSON payload", e)
          store_failed_webhook("unknown", payload, "Invalid JSON: #{e.message}")
          return render json: { error: "Invalid payload" }, status: :bad_request
        rescue Stripe::SignatureVerificationError => e
          log_webhook_error("Invalid webhook signature", e)
          store_failed_webhook("unknown", payload, "Invalid signature: #{e.message}")
          return render json: { error: "Invalid signature" }, status: :bad_request
        end

        # Fast-path idempotency: cache hit means we already completed this event.
        if already_processed?(event.id)
          Rails.logger.info "[Webhook] Duplicate event skipped (cache): #{event.id}"
          return render json: { message: "Event already processed" }, status: :ok
        end

        # Attempt an atomic insert. If two requests race past the cache check,
        # the UNIQUE index on stripe_event_id causes one to raise RecordNotUnique.
        # H1: only skip when the existing row is already "processed" — failed/pending
        # rows should be re-attempted (Stripe will retry, or operator can replay).
        webhook = begin
          Webhook.create!(
            provider:        "stripe",
            event_type:      event.type,
            stripe_event_id: event.id,
            payload:         payload,
            status:          "pending"
          )
        rescue ActiveRecord::RecordNotUnique
          # H2: atomic duplicate guard — another request won the race.
          existing = Webhook.find_by(stripe_event_id: event.id)
          if existing&.status == "processed"
            Rails.logger.info "[Webhook] Duplicate event skipped (DB): #{event.id}"
            mark_as_processed(event.id)
            return render json: { message: "Event already processed" }, status: :ok
          end
          # Existing row is failed/pending — fall through and let this request
          # attempt processing by re-using the existing row.
          Rails.logger.info "[Webhook] Re-attempting #{existing&.status} event: #{event.id}"
          existing
        end

        # Guard against a nil webhook row (should not happen, but be safe).
        unless webhook
          Rails.logger.error "[Webhook] No webhook row for event: #{event.id}"
          return render json: { error: "Processing failed" }, status: :internal_server_error
        end

        # H2 (in-flight): acquire a row-level lock on the Webhook record before
        # processing. Concurrent deliveries of the same event_id queue here; the
        # loser re-checks status after the winner commits and short-circuits 200
        # rather than re-running the handler. Preserves :retry/failed semantics —
        # a failed row (winner returned :retry) is NOT treated as processed, so the
        # next Stripe redelivery will obtain the lock and attempt processing fresh.
        webhook.with_lock do
          # Re-check inside the lock: the winner may have already finished.
          if webhook.status == "processed"
            Rails.logger.info "[Webhook] Duplicate in-flight event skipped (lock): #{event.id}"
            mark_as_processed(event.id)
            next render json: { message: "Event already processed" }, status: :ok
          end

          begin
            webhook.update!(status: "processing")

            # H3: honor the handler result protocol.
            # PaymentEventHandler#handle returns { status: :ok | :ignored | :retry }.
            #   :ok / :ignored → mark processed, write idempotency cache key, 200
            #   :retry         → mark failed, do NOT cache (so Stripe redelivery is
            #                    processed fresh), return 503 so Stripe reschedules
            #   anything else  → treat as :ok (forward-compat for future values)
            result        = PaymentEventHandler.new(event).handle
            result_status = result.is_a?(Hash) ? result[:status] : result

            if result_status == :retry
              log_webhook_error("Handler requested retry for #{event.type}", RuntimeError.new("retry"), event_id: event.id)
              webhook.update!(status: "failed")
              next render json: { error: "Processing failed, will retry" }, status: :service_unavailable
            end

            webhook.update!(status: "processed", processed_at: Time.current)
            mark_as_processed(event.id)
            render json: { message: "Event processed successfully" }, status: :ok

          rescue ActiveRecord::RecordInvalid => e
            log_webhook_error("Validation error for #{event.type}", e, event_id: event.id)
            webhook.update!(status: "failed")
            render json: { error: "Validation failed" }, status: :unprocessable_entity
          rescue ActiveRecord::RecordNotFound => e
            log_webhook_error("Record not found for #{event.type}", e, event_id: event.id)
            webhook.update!(status: "failed")
            render json: { error: "Resource not found" }, status: :not_found
          rescue StandardError => e
            log_webhook_error("Unexpected error for #{event.type}", e, event_id: event.id)
            webhook.update!(status: "failed")
            render json: { error: "Processing failed" }, status: :internal_server_error
          end
        end
      end

      private

      def already_processed?(event_id)
        Rails.cache.exist?(webhook_cache_key(event_id))
      end

      def mark_as_processed(event_id)
        Rails.cache.write(webhook_cache_key(event_id), true, expires_in: 7.days)
      end

      def webhook_cache_key(event_id)
        "webhook_processed:#{event_id}"
      end

      def log_webhook_error(message, exception, context = {})
        Rails.logger.error "[Webhook] #{message}: #{exception.class} — #{exception.message}"
        Rails.logger.error "[Webhook] Context: #{context.inspect}" if context.any?
      end

      # Persists an audit row for events that fail before we have a valid Stripe
      # event object (bad signature, malformed JSON). Caps payload size so a
      # flood of oversized invalid requests can't bloat the DB. (#11)
      def store_failed_webhook(event_type, raw_payload, error_message)
        truncated = raw_payload.to_s.byteslice(0, FAILED_PAYLOAD_CAP)
        Webhook.create!(
          provider:   "stripe",
          event_type: event_type,
          payload:    truncated,
          status:     "failed"
        )
      rescue ActiveRecord::RecordInvalid => e
        Rails.logger.error "[Webhook] Could not persist failed webhook: #{e.message}"
      end
    end
  end
end
