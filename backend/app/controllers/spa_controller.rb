# Serves the built SvelteKit single-page app (copied into public/ at image build
# time) for every client-side route. API, runtime (/r, /p) and /up are matched
# earlier in routes.rb, so this only ever handles SPA navigation paths.
class SpaController < ActionController::Base
  def index
    # 200.html is the SvelteKit SPA fallback shell (for non-prerendered /app
    # routes). Prerendered marketing pages are static files served directly by
    # the static middleware before reaching here.
    fallback = Rails.public_path.join("200.html")
    index_path = File.exist?(fallback) ? fallback : Rails.public_path.join("index.html")
    if File.exist?(index_path)
      send_file index_path, type: "text/html; charset=utf-8", disposition: "inline"
    else
      # Dev: the SPA is served by Vite on :5173; nothing to serve from Rails.
      render plain: "#{Rails.application.config.x.brand_name} API. The SPA dev server runs on http://localhost:5173",
             status: :ok, content_type: "text/plain"
    end
  end
end
