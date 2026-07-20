module Api
  module V1
    # Redeems the single-use code minted by the OAuth callback for the actual JWT.
    # The SPA lands on /auth/callback?code=..., POSTs the code here, and receives the
    # token in the Authorization header — exactly like the normal login response, so the
    # frontend's existing fetch wrapper stores it with no special-casing.
    class OauthController < ApplicationController
      skip_before_action :authenticate_user!

      def exchange
        code = params[:code].to_s
        key = OmniauthCallbacksController.exchange_cache_key(code)
        token = code.present? ? Rails.cache.read(key) : nil

        if token.blank?
          return render_error("Invalid or expired sign-in code", status: :unauthorized)
        end

        Rails.cache.delete(key) # single-use
        response.set_header("Authorization", "Bearer #{token}")
        render json: { data: { token: token } }, status: :ok
      end
    end
  end
end
