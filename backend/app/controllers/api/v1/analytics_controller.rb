require "csv"

module Api
  module V1
    class AnalyticsController < ApplicationController
      def show
        range_days = parse_range(params[:range])
        since = range_days.days.ago

        scans = Scan.joins(:qr_code)
                    .where(qr_codes: { user_id: current_user.id })
                    .where("scans.scanned_at >= ?", since)

        data = AnalyticsBuilder.new(scans, range_days).build
        render json: { data: data }
      end

      def csv
        range_days = parse_range(params[:range])
        since = range_days.days.ago

        scans = Scan.joins(:qr_code)
                    .where(qr_codes: { user_id: current_user.id })
                    .where("scans.scanned_at >= ?", since)
                    .includes(:qr_code)
                    .order("scans.scanned_at DESC")

        csv_content = CSV.generate(headers: true) do |csv_out|
          csv_out << %w[date qr_code_id qr_code_name country city device_type os referrer]
          scans.each do |scan|
            csv_out << [
              scan.scanned_at&.iso8601,
              scan.qr_code_id,
              scan.qr_code&.name,
              scan.country,
              scan.city,
              scan.device_type,
              scan.os,
              scan.referrer
            ]
          end
        end

        send_data csv_content, filename: "analytics-#{Date.today}.csv",
                               type: "text/csv; charset=utf-8",
                               disposition: "attachment"
      end

      private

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
