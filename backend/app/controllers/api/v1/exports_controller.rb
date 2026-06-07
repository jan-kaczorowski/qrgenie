module Api
  module V1
    class ExportsController < ApplicationController
      def show
        host = current_host

        user_data = {
          email: current_user.email,
          name: current_user.name,
          plan: current_user.plan
        }

        campaigns_data = current_user.campaigns.order(:created_at).map do |c|
          {
            id: c.id,
            name: c.name,
            color: c.color,
            qr_codes_count: c.qr_codes.count,
            created_at: c.created_at.iso8601
          }
        end

        landing_pages_data = current_user.landing_pages.order(:created_at).map do |lp|
          entry = {
            id: lp.id,
            slug: lp.slug,
            template: lp.template,
            title: lp.title,
            data: lp.data,
            published: lp.published,
            public_url: "https://#{host}/p/#{lp.slug}",
            created_at: lp.created_at.iso8601,
            updated_at: lp.updated_at.iso8601
          }
          if lp.file.attached?
            entry[:file_url] = Rails.application.routes.url_helpers.rails_blob_url(lp.file, host: host)
            entry[:file_name] = lp.file.filename.to_s
          else
            entry[:file_url] = nil
            entry[:file_name] = nil
          end
          entry
        end

        qr_codes_data = current_user.qr_codes.order(:created_at).map do |qr|
          {
            id: qr.id,
            name: qr.name,
            slug: qr.slug,
            qr_type: qr.qr_type,
            mode: qr.mode,
            status: qr.status,
            short_url: qr.short_url(host),
            encoded_value: qr.encoded_value(host),
            destination: qr.destination,
            scan_count: qr.scan_count,
            last_scan_at: qr.last_scan_at&.iso8601,
            redirect_locked: qr.redirect_locked,
            content: qr.content,
            design: qr.design,
            campaign_id: qr.campaign_id,
            landing_page_id: qr.landing_page_id,
            created_at: qr.created_at.iso8601,
            updated_at: qr.updated_at.iso8601,
            redirect_histories: qr.redirect_histories.order(:created_at).map do |rh|
              {
                from_value: rh.from_value,
                to_value: rh.to_value,
                created_at: rh.created_at.iso8601
              }
            end
          }
        end

        payload = {
          exported_at: Time.current.iso8601,
          user: user_data,
          campaigns: campaigns_data,
          landing_pages: landing_pages_data,
          qr_codes: qr_codes_data
        }

        send_data payload.to_json,
                  type: "application/json",
                  disposition: "attachment",
                  filename: "qr-genie-export-#{Date.current.iso8601}.json"
      end
    end
  end
end
