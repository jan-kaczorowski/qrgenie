module Api
  module V1
    class QrCodesController < ApplicationController
      before_action :set_qr_code, only: [:show, :update, :destroy, :duplicate, :pause, :unpause, :analytics]

      # GET /api/v1/qr_codes
      def index
        codes = current_user.qr_codes

        codes = codes.where(campaign_id: params[:campaign_id]) if params[:campaign_id].present?
        codes = codes.where(qr_type: params[:type]) if params[:type].present?
        codes = codes.where(mode: params[:mode]) if params[:mode].present?
        codes = codes.where("name LIKE ?", "%#{params[:q]}%") if params[:q].present?

        codes = codes.order(created_at: :desc).page(params[:page] || 1).per(20)

        render json: {
          data: serialize_many(codes),
          meta: pagination_meta(codes)
        }
      end

      # POST /api/v1/qr_codes
      def create
        qr = current_user.qr_codes.build(qr_code_params)
        if qr.save
          render json: { data: serialize_one(qr) }, status: :created
        else
          render_error(qr.errors.full_messages, status: :unprocessable_entity)
        end
      end

      # GET /api/v1/qr_codes/:id
      def show
        render json: { data: serialize_one(@qr, include_histories: true) }
      end

      # PATCH /api/v1/qr_codes/:id
      def update
        old_destination = @qr.destination

        if @qr.redirect_locked? && changing_destination?(old_destination)
          return render_error(["Destination is locked for this code"], status: :unprocessable_entity)
        end

        if @qr.update(qr_code_params)
          # Record redirect history when destination changes on dynamic codes
          if @qr.mode == "dynamic" && old_destination.present? &&
             @qr.destination != old_destination
            @qr.redirect_histories.create!(
              from_value: old_destination,
              to_value: @qr.destination
            )
          end
          render json: { data: serialize_one(@qr, include_histories: true) }
        else
          render_error(@qr.errors.full_messages)
        end
      end

      # DELETE /api/v1/qr_codes/:id
      def destroy
        @qr.destroy
        head :no_content
      end

      # POST /api/v1/qr_codes/:id/duplicate
      def duplicate
        clone = @qr.dup
        clone.slug = nil # will be regenerated
        clone.scan_count = 0
        clone.last_scan_at = nil
        clone.name = "#{@qr.name} (copy)"
        if clone.save
          render json: { data: serialize_one(clone) }, status: :created
        else
          render_error(clone.errors.full_messages)
        end
      end

      # POST /api/v1/qr_codes/:id/pause
      def pause
        @qr.pause!
        render json: { data: serialize_one(@qr) }
      end

      # POST /api/v1/qr_codes/:id/unpause
      def unpause
        @qr.unpause!
        render json: { data: serialize_one(@qr) }
      end

      # GET /api/v1/qr_codes/:id/analytics
      def analytics
        range_days = parse_range(params[:range])
        since = range_days.days.ago
        render json: { data: AnalyticsBuilder.new(@qr.scans.where("scanned_at >= ?", since), range_days).build }
      end

      private

      def set_qr_code
        @qr = current_user.qr_codes.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render_error(["QR code not found"], status: :not_found)
      end

      def qr_code_params
        params.require(:qr_code).permit(
          :name, :qr_type, :mode, :destination, :campaign_id, :landing_page_id,
          :redirect_locked,
          content: {},
          design: [:fg, :style, :frame_label, :logo]
        )
      end

      # True when the incoming params would change the destination to a new value.
      def changing_destination?(old_destination)
        params.dig(:qr_code, :destination).present? &&
          params[:qr_code][:destination] != old_destination
      end

      def serialize_one(qr, include_histories: false)
        flat = flatten_resource(QrCodeSerializer, qr)
        if include_histories
          flat[:redirect_histories] = qr.redirect_histories.order(created_at: :desc).map do |rh|
            {
              id: rh.id,
              from_value: rh.from_value,
              to_value: rh.to_value,
              created_at: rh.created_at
            }
          end
        end
        flat
      end

      def serialize_many(codes)
        codes.map { |qr| serialize_one(qr) }
      end

      def pagination_meta(collection)
        {
          current_page: collection.current_page,
          total_pages: collection.total_pages,
          total_count: collection.total_count
        }
      end

      def parse_range(range_str)
        case range_str
        when "7d" then 7
        when "14d" then 14
        when "90d" then 90
        else 30
        end
      end
    end
  end
end
