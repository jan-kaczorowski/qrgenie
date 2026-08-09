class PaymentService
  class PaymentError < StandardError; end
  class InvalidProductError < PaymentError; end
  class PaymentProcessingError < PaymentError
    attr_reader :provider_error

    def initialize(message, provider_error = nil)
      super(message)
      @provider_error = provider_error
    end
  end
  class PortalSessionError < PaymentError; end
  class PlanChangeError < PaymentError; end

  # Tier rank shared with PaymentEventHandler::PLAN_TIER — used to decide
  # upgrade vs downgrade for an in-app plan change.
  PLAN_TIER = { "free" => 0, "pro" => 1, "business" => 2 }.freeze

  class << self
    # Returns the Stripe Checkout Session URL for the given user + product.
    # Creates a Stripe Customer / PaymentAccount if the user doesn't have one yet.
    #
    # B2B guard: a company buyer must pass user.has_complete_billing? before we
    # open a checkout session.  This requires company_name, a valid tax ID
    # (NipValidator checksum for PL; presence for non-PL), and a postal address.
    # VIES validity is NOT required — a VIES failure only affects VAT treatment,
    # never blocks payment.  Person buyers only need has_complete_billing? to be
    # consistent (address required), but the guard only fires for company here
    # because person completeness is enforced at the profile-save step.
    def create_checkout_session(user, product)
      raise InvalidProductError, "Product not found or inactive" unless product&.active?

      if user.buyer_type == "company" && !user.has_complete_billing?
        raise InvalidProductError,
              "Company billing profile is incomplete — " \
              "company name, tax ID (NIP/VAT), and address are all required before checkout"
      end

      payment_account = find_or_create_payment_account(user)

      session = Stripe::Checkout::Session.create(
        customer:                    payment_account.external_customer_id,
        mode:                        "subscription",
        billing_address_collection:  "required",
        line_items:                  [ product.to_stripe_line_item ],
        success_url:                 "#{base_url}/app/billing?checkout=success",
        cancel_url:                  "#{base_url}/app/billing?checkout=cancel",
        metadata: {
          user_id:    user.id,
          product_id: product.id,
          plan_key:   product.plan_key,
          interval:   product.interval
        },
        subscription_data: {
          metadata: {
            user_id:    user.id,
            product_id: product.id
          }
        }
      )

      session.url
    rescue Stripe::StripeError => e
      raise PaymentProcessingError.new("Failed to create checkout session: #{e.message}", e)
    end

    # Returns the Stripe Billing Portal URL for the given user.
    def create_billing_portal_session(user)
      payment_account = user.payment_accounts.find_by(provider: "stripe")
      raise PortalSessionError, "No Stripe payment account found for user" unless payment_account

      session = Stripe::BillingPortal::Session.create(
        customer:   payment_account.external_customer_id,
        return_url: "#{base_url}/app/billing"
      )

      session.url
    rescue Stripe::StripeError => e
      raise PortalSessionError.new("Failed to create billing portal session: #{e.message}", e)
    end

    # Schedule a downgrade from the user's active PAID subscription to a lower
    # PAID plan (target_product), taking effect at current_period_end with NO
    # immediate proration/charge.
    #
    # Implemented with a Stripe Subscription Schedule wrapping the existing
    # subscription:
    #   phase 1 — the CURRENT price, from the subscription's current_period_start
    #             until current_period_end (unchanged, no proration);
    #   phase 2 — the TARGET plan's price, starting at current_period_end.
    #
    # end_behavior: "release" leaves the subscription standalone (not schedule-
    # bound) once phase 2 begins. proration_behavior: "none" guarantees no
    # mid-cycle charge.
    #
    # The webhook (customer.subscription.updated with schedule set) then records
    # pending_plan_key on the Subscription. Returns the created/updated
    # Stripe::SubscriptionSchedule.
    #
    # `local_subscription` is the app's Subscription row (external_id → Stripe
    # subscription id, current_period_end → a Time). The live Stripe subscription
    # is retrieved here to discover any existing schedule id.
    def schedule_downgrade(local_subscription, target_product)
      raise PlanChangeError, "No target plan" unless target_product&.active?

      stripe_sub  = retrieve_stripe_subscription(local_subscription)
      period_end  = local_subscription.current_period_end.to_i

      # Create (or reuse) a schedule anchored to the live subscription.
      schedule =
        if stripe_sub.respond_to?(:schedule) && stripe_sub.schedule.present?
          Stripe::SubscriptionSchedule.retrieve(stripe_sub.schedule)
        else
          Stripe::SubscriptionSchedule.create(from_subscription: local_subscription.external_id)
        end

      current_phase = schedule.phases.first

      # A schedule phase item can only reference an existing Price id (inline
      # product_data is Checkout-only), so mint a Price for the target plan first
      # — Stripe::Price.create accepts product_data. The phase item also carries
      # metadata.product_id so PaymentEventHandler can resolve the plan on the
      # resulting customer.subscription.updated / subscription_schedule.updated.
      target_price = Stripe::Price.create(target_product.to_stripe_price_params)

      Stripe::SubscriptionSchedule.update(
        schedule.id,
        end_behavior: "release",
        proration_behavior: "none",
        phases: [
          {
            items: current_phase.items.map { |i| { price: i.price, quantity: i.quantity || 1 } },
            start_date: current_phase.start_date,
            end_date: period_end
          },
          {
            items: [ { price: target_price.id, quantity: 1, metadata: { product_id: target_product.id } } ],
            start_date: period_end
          }
        ]
      )
    rescue Stripe::StripeError => e
      raise PlanChangeError.new("Failed to schedule downgrade: #{e.message}", e)
    end

    # Release any Subscription Schedule attached to the local subscription, so the
    # subscription keeps its current plan and no pending change remains.
    # Idempotent: a missing schedule is a no-op success.
    def release_scheduled_downgrade(local_subscription)
      stripe_sub  = retrieve_stripe_subscription(local_subscription)
      schedule_id = stripe_sub.respond_to?(:schedule) ? stripe_sub.schedule : nil
      return nil if schedule_id.blank?

      Stripe::SubscriptionSchedule.release(schedule_id)
    rescue Stripe::StripeError => e
      # "cannot be released" (already released/no schedule) is benign here.
      raise PlanChangeError.new("Failed to release scheduled downgrade: #{e.message}", e)
    end

    # Retrieve the live Stripe Subscription object for a local Subscription row.
    def retrieve_stripe_subscription(local_subscription)
      Stripe::Subscription.retrieve(local_subscription.external_id)
    rescue Stripe::StripeError => e
      raise PlanChangeError.new("Failed to retrieve subscription: #{e.message}", e)
    end

    private

    # Finds the user's Stripe PaymentAccount, or creates one along with a
    # Stripe Customer object.
    #
    # Concurrent checkouts for the same user could both pass the initial
    # find_by and each create a Stripe Customer, resulting in duplicate
    # customers and split payment history. We prevent this with two guards:
    #
    #   1. user.with_lock — serialises concurrent calls at the DB row level
    #      so only one thread proceeds to the Stripe API call at a time.
    #   2. rescue RecordNotUnique — belt-and-suspenders for any path that
    #      bypasses the lock (e.g. distributed processes on separate DB
    #      connections). On collision we re-fetch the row the winner wrote.
    def find_or_create_payment_account(user)
      # Fast path: account already exists, no lock needed.
      account = user.payment_accounts.find_by(provider: "stripe")
      return account if account&.external_customer_id.present?

      user.with_lock do
        # Re-check inside the lock; another request may have created it
        # while we were waiting.
        account = user.payment_accounts.find_by(provider: "stripe")
        return account if account&.external_customer_id.present?

        customer = Stripe::Customer.create(
          email:    user.email,
          name:     user.name,
          metadata: { user_id: user.id }
        )

        begin
          user.payment_accounts.create!(
            provider:             "stripe",
            external_customer_id: customer.id,
            active:               true
          )
        rescue ActiveRecord::RecordNotUnique
          # Extremely unlikely inside a lock, but possible across processes.
          # The winner already committed a row; return it.
          user.payment_accounts.find_by!(provider: "stripe")
        end
      end
    rescue Stripe::StripeError => e
      raise PaymentProcessingError.new("Failed to create Stripe customer: #{e.message}", e)
    end

    def base_url
      ENV.fetch("APP_BASE_URL", "http://localhost:5173")
    end
  end
end
