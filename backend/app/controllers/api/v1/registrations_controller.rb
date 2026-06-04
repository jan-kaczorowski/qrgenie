module Api
  module V1
    class RegistrationsController < Devise::RegistrationsController
      respond_to :json
      skip_before_action :authenticate_user!

      private

      def respond_with(resource, _opts = {})
        if resource.persisted?
          render json: { data: user_data(resource) }, status: :created
        else
          render json: { errors: resource.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def sign_up_params
        params.require(:user).permit(:email, :password, :name)
      end

      def user_data(user)
        {
          id: user.id,
          email: user.email,
          name: user.name,
          plan: user.plan,
          created_at: user.created_at
        }
      end
    end
  end
end
