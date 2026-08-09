module Api
  module V1
    class BillingController < ApplicationController
      # GET /api/v1/billing
      # Returns the current user's plan and active subscription (with nested product).
      def show
        subscription = active_subscription

        render_success({
          plan:         current_user.plan,
          subscription: subscription ? serialize_subscription(subscription) : nil
        })
      end

      # POST /api/v1/checkout
      # Body: { plan: "pro", interval: "month" }
      # Returns: { url: <Stripe Checkout URL> }
      def checkout
        product = Product.active.find_by!(
          plan_key: checkout_params[:plan],
          interval: checkout_params[:interval]
        )

        url = PaymentService.create_checkout_session(current_user, product)
        render_success({ url: url }, status: :ok)
      rescue ActiveRecord::RecordNotFound
        render_error([ "Plan not found: #{checkout_params[:plan]}/#{checkout_params[:interval]}" ], status: :not_found)
      rescue PaymentService::InvalidProductError => e
        render_error([ e.message ], status: :unprocessable_entity)
      rescue PaymentService::PaymentProcessingError => e
        Rails.logger.error "[BillingController] checkout error: #{e.message}"
        render_error([ e.message ], status: :service_unavailable)
      end

      # POST /api/v1/billing/change_plan
      # Body: { plan: "pro", interval: "month" }
      #
      # Tier-aware plan change for an existing paying customer:
      #   - UPGRADE (target tier > current): fall back to the immediate Checkout
      #     flow (returns { url } — the SPA redirects to Stripe).
      #   - DOWNGRADE to a lower PAID tier: create/update a Stripe Subscription
      #     Schedule so the change takes effect at period end with no proration.
      #     Returns { action: "scheduled", subscription: ... } refreshed billing.
      #   - DOWNGRADE to Free: no Checkout (that would create a 2nd sub); returns
      #     { url } for the billing portal where the user cancels.
      def change_plan
        target = Product.active.find_by!(
          plan_key: checkout_params[:plan],
          interval: checkout_params[:interval]
        )

        subscription = active_subscription
        current_plan = current_user.plan
        target_tier  = PaymentService::PLAN_TIER.fetch(target.plan_key, 0)
        current_tier = PaymentService::PLAN_TIER.fetch(current_plan, 0)

        if target.plan_key == current_plan
          return render_error([ "Already on this plan" ], status: :unprocessable_entity)
        end

        if target_tier > current_tier
          # Upgrade — keep the existing immediate Checkout behavior.
          url = PaymentService.create_checkout_session(current_user, target)
          return render_success({ action: "checkout", url: url }, status: :ok)
        end

        if target.plan_key == "free"
          # Downgrade to Free is handled via the billing portal (cancel).
          url = PaymentService.create_billing_portal_session(current_user)
          return render_success({ action: "portal", url: url }, status: :ok)
        end

        # Downgrade to a lower PAID tier — schedule at period end.
        unless subscription
          return render_error([ "No active subscription to change" ], status: :unprocessable_entity)
        end

        PaymentService.schedule_downgrade(subscription, target)
        UserLog.record(current_user, "subscription.downgrade_scheduled", {
          external_id:  subscription.external_id,
          from_plan:    current_plan,
          to_plan:      target.plan_key,
          effective_at: subscription.current_period_end&.iso8601
        })

        render_success({ action: "scheduled", subscription: serialize_subscription(subscription.reload) }, status: :ok)
      rescue ActiveRecord::RecordNotFound
        render_error([ "Plan not found: #{checkout_params[:plan]}/#{checkout_params[:interval]}" ], status: :not_found)
      rescue PaymentService::PlanChangeError, PaymentService::PaymentProcessingError => e
        Rails.logger.error "[BillingController] change_plan error: #{e.message}"
        render_error([ e.message ], status: :unprocessable_entity)
      end

      # POST /api/v1/billing/cancel_downgrade
      # Releases any scheduled downgrade so the subscription keeps its current
      # plan. Clears pending_plan_key. Returns refreshed billing state.
      def cancel_downgrade
        subscription = active_subscription
        unless subscription
          return render_error([ "No active subscription" ], status: :unprocessable_entity)
        end

        PaymentService.release_scheduled_downgrade(subscription)

        # Clear locally too (the schedule.released webhook also does this, but we
        # reflect it immediately for the response).
        if subscription.pending_plan_key.present?
          subscription.update!(pending_plan_key: nil, pending_plan_effective_at: nil)
          UserLog.record(current_user, "subscription.downgrade_canceled", {
            external_id: subscription.external_id
          })
        end

        render_success({ subscription: serialize_subscription(subscription.reload) }, status: :ok)
      rescue PaymentService::PlanChangeError, PaymentService::PaymentProcessingError => e
        Rails.logger.error "[BillingController] cancel_downgrade error: #{e.message}"
        render_error([ e.message ], status: :unprocessable_entity)
      end

      # POST /api/v1/billing_portal
      # Returns: { url: <Stripe Billing Portal URL> }
      def billing_portal
        url = PaymentService.create_billing_portal_session(current_user)
        render_success({ url: url }, status: :ok)
      rescue PaymentService::PortalSessionError => e
        render_error([ e.message ], status: :unprocessable_entity)
      rescue PaymentService::PaymentProcessingError => e
        Rails.logger.error "[BillingController] billing portal error: #{e.message}"
        render_error([ e.message ], status: :service_unavailable)
      end

      private

      def checkout_params
        params.permit(:plan, :interval)
      end

      def active_subscription
        current_user.subscriptions
          .includes(:product)
          .where(status: %w[active trialing])
          .order(created_at: :desc)
          .first
      end

      def serialize_subscription(sub)
        pending_product = sub.pending_plan_key.present? ? Product.for(sub.pending_plan_key, sub.product&.interval) : nil

        {
          id:                        sub.id,
          external_id:               sub.external_id,
          status:                    sub.status,
          current_period_start:      sub.current_period_start,
          current_period_end:        sub.current_period_end,
          cancel_at_period_end:      sub.cancel_at_period_end,
          quantity:                  sub.quantity,
          pending_plan_key:          sub.pending_plan_key,
          pending_plan_effective_at: sub.pending_plan_effective_at&.iso8601,
          pending_plan_name:         pending_product&.name,
          product:                   serialize_product(sub.product)
        }
      end

      def serialize_product(product)
        return nil if product.nil?

        {
          name:     product.name,
          plan_key: product.plan_key,
          interval: product.interval
        }
      end
    end
  end
end
