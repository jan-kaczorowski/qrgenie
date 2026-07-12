module Api
  module V1
    class UsersController < ApplicationController
      def me
        render json: { data: serialize_user(current_user) }
      end

      # PATCH /api/v1/me — update the signed-in user's profile (name/email).
      def update_me
        if current_user.update(user_params)
          render json: { data: serialize_user(current_user) }
        else
          render_error(current_user.errors.full_messages, status: :unprocessable_entity)
        end
      end

      private

      def user_params
        params.require(:user).permit(
          :name, :email,
          # Billing fields (M2) — persisted via PATCH /api/v1/me
          :buyer_type, :company_name, :nip,
          :street, :city, :zip, :countrycode
        )
      end

      def serialize_user(user)
        {
          id:           user.id,
          email:        user.email,
          name:         user.name,
          plan:         user.plan,
          created_at:   user.created_at,
          # Billing fields — included so the settings form can pre-fill
          buyer_type:   user.buyer_type,
          company_name: user.company_name,
          nip:          user.nip,
          street:       user.street,
          city:         user.city,
          zip:          user.zip,
          countrycode:  user.countrycode
        }
      end
    end
  end
end
