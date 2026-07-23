module Api
  module V1
    # Handles the OAuth provider callbacks (Google / Microsoft-Entra / Facebook).
    #
    # OmniAuth's middleware performs the request phase and the provider code exchange,
    # then routes here with request.env["omniauth.auth"] populated. Because this is a
    # JWT/SPA app (no cookie login session), we hand the SPA a single-use exchange code
    # (see Api::V1::OauthController#exchange) that maps to the resolved user. The JWT
    # itself is minted at redemption time, so no long-lived token is ever stored at rest.
    class OmniauthCallbacksController < ApplicationController
      skip_before_action :authenticate_user!

      # Seconds a one-time exchange code stays valid before the SPA must redeem it.
      EXCHANGE_TTL = 60

      def google_oauth2 = handle
      def facebook      = handle
      def entra_id      = handle

      # Invoked by OmniAuth.config.on_failure (provider denied / error / CSRF state
      # mismatch). Bounce back to the SPA login page with a machine-readable reason.
      def failure
        reason = params[:message].presence || request.env.dig("omniauth.error.type").to_s.presence || "failed"
        redirect_to spa_url("/login", oauth_error: reason), allow_other_host: true
      end

      private

      def handle
        user = OauthAuthenticationService.new(request.env["omniauth.auth"]).call
        code = issue_exchange_code(user)
        redirect_to spa_url("/auth/callback", code: code), allow_other_host: true
      rescue OauthAuthenticationService::Error => e
        Rails.logger.warn("OAuth login failed: #{e.class} (#{e.code})")
        redirect_to spa_url("/login", oauth_error: e.code), allow_other_host: true
      end

      # Stash the user id (NOT a token) under a single-use, short-lived code.
      def issue_exchange_code(user)
        code = SecureRandom.urlsafe_base64(32)
        Rails.cache.write(self.class.exchange_cache_key(code), user.id, expires_in: EXCHANGE_TTL)
        code
      end

      # Build an absolute SPA URL. Prefer trusted config (APP_BASE_URL); otherwise use the
      # request origin only when its host is allowlisted, else a safe default.
      def spa_url(path, **query)
        uri = URI.join(frontend_base, path)
        uri.query = query.to_query if query.present?
        uri.to_s
      end

      # Keep the post-login SPA redirect on the same domain the user started from (this app
      # serves several — qrgenie.io / skanuj.io / staging). Fall back to APP_BASE_URL only
      # for an unrecognized/spoofed Host, guarding against open-redirect. OAUTH_ALLOWED_HOSTS
      # is defined in config/initializers/omniauth.rb.
      def frontend_base
        return request.base_url if request.host.to_s.match?(OAUTH_ALLOWED_HOSTS)

        ENV["APP_BASE_URL"].presence || "https://qrgenie.io"
      end

      class << self
        def exchange_cache_key(code) = "oauth_exchange:#{code}"
      end
    end
  end
end
