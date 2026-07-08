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

  class << self
    # Returns the Stripe Checkout Session URL for the given user + product.
    # Creates a Stripe Customer / PaymentAccount if the user doesn't have one yet.
    def create_checkout_session(user, product)
      raise InvalidProductError, "Product not found or inactive" unless product&.active?

      payment_account = find_or_create_payment_account(user)

      session = Stripe::Checkout::Session.create(
        customer: payment_account.external_customer_id,
        mode: "subscription",
        line_items: [ product.to_stripe_line_item ],
        success_url: "#{base_url}/app/billing?checkout=success",
        cancel_url:  "#{base_url}/app/billing?checkout=cancel",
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
