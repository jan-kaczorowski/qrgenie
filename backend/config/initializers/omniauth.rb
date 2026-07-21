# OmniAuth social login (Google, Microsoft/Entra, Facebook).
#
# This is an API-only app (no Devise :omniauthable, no server-rendered forms), so we
# mount OmniAuth directly as Rack middleware and route the provider callbacks to a plain
# controller (see Api::V1::OmniauthCallbacksController). The SPA initiates the flow with a
# full-page GET navigation to /api/v1/auth/:provider.
#
# CSRF: we intentionally do NOT use omniauth-rails_csrf_protection — it enforces a Rails
# authenticity token on the request-phase POST, which a JWT SPA cannot supply. Instead we
# allow GET initiation and rely on omniauth-oauth2's session-backed `state` parameter to
# protect the callback. This requires the session middleware re-added in
# config/application.rb (Cookies + Session::CookieStore) to persist `state`.

OmniAuth.config.path_prefix = "/api/v1/auth"
OmniAuth.config.allowed_request_methods = %i[get]
OmniAuth.config.silence_get_warning = true
OmniAuth.config.logger = Rails.logger

# Pin the callback host to our canonical origin so the OAuth `redirect_uri` sent to the
# provider is stable and always matches what's registered in the provider console —
# instead of being rebuilt from the incoming request, which is unreliable behind the
# Miget TLS proxy (X-Forwarded-* rewriting). When APP_BASE_URL is unset (e.g. a bare
# local run), this is nil and OmniAuth falls back to the request URL.
#
# Consequence: the redirect URI to register everywhere is
#   <APP_BASE_URL>/api/v1/auth/<provider>/callback
# In prod/staging APP_BASE_URL is always set (config/deploy*.yml); locally, set it to your
# SPA origin (e.g. http://localhost:5173) so both the redirect_uri and the post-login SPA
# redirect share that host (the Vite dev server proxies /api → :3000).
OmniAuth.config.full_host = ENV["APP_BASE_URL"].presence

# On any provider/strategy error, hand off to our controller's #failure action, which
# redirects the browser back to the SPA login page with an error code.
OmniAuth.config.on_failure = proc do |env|
  Api::V1::OmniauthCallbacksController.action(:failure).call(env)
end

# insert_after (rather than `use`) makes the ordering dependency explicit: OmniAuth must
# run after the session store so it can read/write the OAuth `state`/`nonce`.
Rails.application.config.middleware.insert_after(
  ActionDispatch::Session::CookieStore,
  OmniAuth::Builder
) do
  provider :google_oauth2,
    ENV["GOOGLE_CLIENT_ID"], ENV["GOOGLE_CLIENT_SECRET"],
    {
      scope: "email,profile",
      prompt: "select_account",
      # By default omniauth-google-oauth2 lets request params override EVERY authorize
      # option — including `state` and `redirect_uri`, which would let a crafted init URL
      # fixate the CSRF state or redirect the token. Restrict overrides to benign options.
      overridable_authorize_options: %i[scope prompt login_hint hd access_type]
    }

  provider :facebook,
    ENV["FACEBOOK_APP_ID"], ENV["FACEBOOK_APP_SECRET"],
    { scope: "email", info_fields: "name,email" }

  provider :entra_id,
    {
      client_id:     ENV["MICROSOFT_CLIENT_ID"],
      client_secret: ENV["MICROSOFT_CLIENT_SECRET"],
      # "common" allows both personal Microsoft accounts and work/school (org) accounts.
      tenant_id:     ENV.fetch("MICROSOFT_TENANT_ID", "common"),
      scope:         "openid email profile"
    }
end
