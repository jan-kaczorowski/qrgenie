module Api
  module V1
    # Redeems the single-use code minted by the OAuth callback for a JWT. The SPA lands on
    # /auth/callback?code=..., POSTs the code here, and receives a freshly-minted token in
    # the Authorization header — exactly like the normal login response, so the frontend's
    # existing fetch wrapper stores it with no special-casing.
    class OauthController < ApplicationController
      skip_before_action :authenticate_user!

      def exchange
        code = params[:code].to_s
        key = OmniauthCallbacksController.exchange_cache_key(code)

        # Delete-if-present is the atomic consume: only the first redemption gets the id.
        user_id = code.present? ? Rails.cache.read(key) : nil
        user_id = nil unless user_id && Rails.cache.delete(key)
        user = user_id && User.find_by(id: user_id)

        if user.nil?
          return render_error("Invalid or expired sign-in code", status: :unauthorized)
        end

        # Mint the token exactly as devise-jwt's login dispatch would (same encoder).
        token, _payload = Warden::JWTAuth::UserEncoder.new.call(user, :user, nil)
        response.set_header("Authorization", "Bearer #{token}")
        render json: { data: { id: user.id, email: user.email } }, status: :ok
      end
    end
  end
end
