module Api
  module V1
    class SessionsController < Devise::SessionsController
      respond_to :json
      skip_before_action :authenticate_user!

      private

      def respond_with(resource, _opts = {})
        render json: { data: user_data(resource) }, status: :ok
      end

      def respond_to_on_destroy(non_navigational_status: :no_content)
        render json: {}, status: :ok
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
