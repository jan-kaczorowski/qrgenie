module Rack
  # Path-aware Cache-Control for statically served files.
  #
  # The SPA build (SvelteKit adapter-static) puts content-hashed assets under
  # /_app/immutable/ — those can be cached forever. But public/ also holds
  # NON-hashed files (index.html, 200.html, prerendered route HTML, sitemap.xml)
  # whose URLs never change; caching those for a year means returning visitors
  # keep an old index.html that references deleted JS chunks long after a deploy.
  #
  # This wraps the static file server and rewrites the far-future Cache-Control
  # (set via config.public_file_server.headers) so only hashed assets stay
  # immutable; everything else must revalidate on each load (cheap 304s via the
  # static server's etag/last-modified).
  class StaticCacheControl
    IMMUTABLE  = "public, max-age=31536000, immutable".freeze
    REVALIDATE = "public, max-age=0, must-revalidate".freeze

    def initialize(app)
      @app = app
    end

    def call(env)
      status, headers, body = @app.call(env)
      # Only touch responses the static file server already tagged with a
      # Cache-Control header (dynamic Rails/API responses are left untouched).
      key = if headers.key?("cache-control") then "cache-control"
      elsif headers.key?("Cache-Control") then "Cache-Control"
      end
      if key
        path = env["PATH_INFO"].to_s
        headers[key] = path.start_with?("/_app/immutable/") ? IMMUTABLE : REVALIDATE
      end
      [ status, headers, body ]
    end
  end
end
