module Api
  module V1
    class QrImagesController < ApplicationController
      skip_before_action :authenticate_user!

      # GET/POST /api/v1/qr.svg
      def svg
        renderer = build_renderer
        send_data renderer.svg,
                  type: "image/svg+xml",
                  disposition: "inline",
                  filename: "qrcode.svg"
      rescue => e
        render json: { errors: [e.message] }, status: :unprocessable_entity
      end

      # GET/POST /api/v1/qr.png
      def png
        renderer = build_renderer
        send_data renderer.png,
                  type: "image/png",
                  disposition: "inline",
                  filename: "qrcode.png"
      rescue => e
        render json: { errors: [e.message] }, status: :unprocessable_entity
      end

      # GET/POST /api/v1/qr.pdf
      def pdf
        renderer = build_renderer
        send_data renderer.pdf,
                  type: "application/pdf",
                  disposition: "inline",
                  filename: "qrcode.pdf"
      rescue => e
        render json: { errors: [e.message] }, status: :unprocessable_entity
      end

      private

      def qr_params
        if request.get?
          params.permit(:data, :style, :fg, :frame, :logo, :size, :ecc)
        else
          params.permit(:data, :style, :fg, :frame, :logo, :size, :ecc)
        end
      end

      def build_renderer
        p = qr_params
        QrRenderer.new(
          data:  (p[:data].presence || "https://#{Rails.application.config.x.brand_domain}"),
          style: p[:style] || "square",
          fg:    p[:fg] || "gradient",
          frame: p[:frame],
          logo:  p[:logo],
          size:  (p[:size] || 400).to_i,
          ecc:   p[:ecc]
        )
      end
    end
  end
end
