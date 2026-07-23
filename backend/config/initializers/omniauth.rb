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

# Hosts we own and will build OAuth redirect URIs / SPA redirects for. This app is
# multi-domain (one deployment serves qrgenie.io in EN and skanuj.io in PL; staging is
# on fintechstudio.io), and APP_BASE_URL is a single fixed value that does NOT match the
# host a given user is on. So we derive the callback host from the request instead, which
# keeps the whole OAuth round-trip on the domain the user started from. Shared with
# Api::V1::OmniauthCallbacksController for the post-login SPA redirect.
OAUTH_ALLOWED_HOSTS =
  /\A(localhost(:\d+)?|127\.0\.0\.1(:\d+)?|([a-z0-9-]+\.)*(qrgenie\.io|skanuj\.io|fintechstudio\.io))\z/i

# Build the OAuth `redirect_uri` from the incoming request host (not a fixed APP_BASE_URL),
# so it always matches the domain the user is on — the value they must register in the
# provider console is <that origin>/api/v1/auth/<provider>/callback. HTTPS is forced
# outside dev/test (prod/staging run behind Miget's TLS proxy with assume_ssl/force_ssl).
# Unknown/spoofed hosts fall back to APP_BASE_URL rather than being trusted.
OmniAuth.config.full_host = lambda do |env|
  req = Rack::Request.new(env)
  if req.host&.match?(OAUTH_ALLOWED_HOSTS)
    scheme = Rails.env.local? ? req.scheme : "https"
    port = [80, 443, nil].include?(req.port) ? "" : ":#{req.port}"
    "#{scheme}://#{req.host}#{port}"
  else
    ENV["APP_BASE_URL"].presence
  end
end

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
