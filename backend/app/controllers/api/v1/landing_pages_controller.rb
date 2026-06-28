module Api
  module V1
    class LandingPagesController < ApplicationController
      before_action :set_landing_page, only: [:show, :update, :destroy, :attach_file, :remove_file]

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

      def attach_file
        uploaded = params[:file]

        unless uploaded.present?
          return render_error(["file param is required"], status: :unprocessable_entity)
        end

        unless uploaded.content_type == "application/pdf"
          return render_error(["Only PDF files are accepted"], status: :unprocessable_entity)
        end

        if uploaded.size > 20.megabytes
          return render_error(["File must be 20 MB or smaller"], status: :unprocessable_entity)
        end

        @landing_page.file.attach(uploaded)
        render json: { data: serialize(@landing_page) }, status: :ok
      end

      def remove_file
        @landing_page.file.purge if @landing_page.file.attached?
        render json: { data: serialize(@landing_page) }, status: :ok
      end

      private

      def set_landing_page
        @landing_page = current_user.landing_pages.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(["Landing page not found"], status: :not_found)
      end

      def landing_page_params
        params.require(:landing_page).permit(:template, :title, :published, :language, data: {})
      end

      def serialize(lp)
        flatten_resource(LandingPageSerializer, lp)
      end
    end
  end
end
