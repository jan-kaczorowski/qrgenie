module Api
  module V1
    class LandingPagesController < ApplicationController
      before_action :set_landing_page, only: [:show, :update, :destroy]

      def index
        pages = current_user.landing_pages.order(created_at: :desc)
        render json: { data: pages.map { |lp| serialize(lp) } }
      end

      def create
        lp = current_user.landing_pages.build(landing_page_params)
        if lp.save
          render json: { data: serialize(lp) }, status: :created
        else
          render_error(lp.errors.full_messages)
        end
      end

      def show
        render json: { data: serialize(@landing_page) }
      end

      def update
        if @landing_page.update(landing_page_params)
          render json: { data: serialize(@landing_page) }
        else
          render_error(@landing_page.errors.full_messages)
        end
      end

      def destroy
        @landing_page.destroy
        head :no_content
      end

      private

      def set_landing_page
        @landing_page = current_user.landing_pages.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(["Landing page not found"], status: :not_found)
      end

      def landing_page_params
        params.require(:landing_page).permit(:template, :title, :published, data: {})
      end

      def serialize(lp)
        flatten_resource(LandingPageSerializer, lp)
      end
    end
  end
end
