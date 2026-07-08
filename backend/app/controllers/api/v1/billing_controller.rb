module Api
  module V1
    class BillingController < ApplicationController
      # GET /api/v1/billing
      # Returns the current user's plan and active subscription (with nested product).
      def show
        subscription = current_user.subscriptions
          .includes(:product)
          .where(status: %w[active trialing])
          .order(created_at: :desc)
          .first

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
        render_error(["Plan not found: #{checkout_params[:plan]}/#{checkout_params[:interval]}"], status: :not_found)
      rescue PaymentService::InvalidProductError => e
        render_error([ e.message ], status: :unprocessable_entity)
      rescue PaymentService::PaymentProcessingError => e
        Rails.logger.error "[BillingController] checkout error: #{e.message}"
        render_error([ e.message ], status: :service_unavailable)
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

      def serialize_subscription(sub)
        {
          id:                   sub.id,
          external_id:          sub.external_id,
          status:               sub.status,
          current_period_start: sub.current_period_start,
          current_period_end:   sub.current_period_end,
          cancel_at_period_end: sub.cancel_at_period_end,
          quantity:             sub.quantity,
          product:              serialize_product(sub.product)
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
