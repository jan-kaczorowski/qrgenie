module Runtime
  class RedirectsController < BaseController
    def show
      qr = QrCode.find_by(slug: params[:slug], mode: "dynamic")

      unless qr
        render plain: t("qrgenie.errors.qr_not_found"), status: :not_found
        return
      end

      log_scan(qr)

      if qr.status == "paused"
        render "paused", layout: false, status: :ok
        return
      end

      # active or safe_mode: redirect to destination or landing page
      destination = resolve_destination(qr)
      if destination.present?
        redirect_to destination, allow_other_host: true, status: :found
      else
        render plain: t("qrgenie.errors.no_destination"), status: :not_found
      end
    end

    private

    def resolve_destination(qr)
      if qr.landing_page_id.present?
        lp = qr.landing_page
        return "#{request.protocol}#{request.host_with_port}/p/#{lp.slug}" if lp
      end
      qr.destination
    end
  end
end
