module Api
  module V1
    # Handles the OAuth provider callbacks (Google / Microsoft-Entra / Facebook).
    #
    # OmniAuth's middleware performs the request phase and the provider code exchange,
    # then routes here with request.env["omniauth.auth"] populated. Because this is a
    # JWT/SPA app (no cookie login session), we mint a devise-jwt token for the resolved
    # user directly and hand it to the SPA via a single-use exchange code (see
    # Api::V1::OauthController#exchange) — keeping the 30-day token out of the redirect URL.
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

      # Mint a token identical to the one the login endpoint issues (same encoder
      # devise-jwt uses internally), then stash it under a single-use code.
      def issue_exchange_code(user)
        token, _payload = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
        code = SecureRandom.urlsafe_base64(32)
        Rails.cache.write(self.class.exchange_cache_key(code), token, expires_in: EXCHANGE_TTL)
        code
      end

      # Build an absolute SPA URL. In production the SPA is same-origin (Rails serves it),
      # so APP_BASE_URL is optional and we fall back to the request's own origin.
      def spa_url(path, **query)
        base = ENV["APP_BASE_URL"].presence || request.base_url
        uri = URI.join(base, path)
        uri.query = query.to_query if query.present?
        uri.to_s
      end

      class << self
        def exchange_cache_key(code) = "oauth_exchange:#{code}"
      end
    end
  end
end
