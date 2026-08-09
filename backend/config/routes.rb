Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # ── Auth (Devise + JWT) ──────────────────────────────────────────────────
  devise_for :users,
    path: "",
    path_names: {
      sign_in: "api/v1/login",
      sign_out: "api/v1/logout",
      registration: "api/v1/signup"
    },
    controllers: {
      sessions: "api/v1/sessions",
      registrations: "api/v1/registrations"
    }

  # ── JSON API ─────────────────────────────────────────────────────────────
  namespace :api do
    namespace :v1 do
      get   "me" => "users#me"
      patch "me" => "users#update_me"

      # ── Social login (OmniAuth) ──────────────────────────────────────────
      # The request phase (/api/v1/auth/:provider) is answered by the OmniAuth
      # Rack middleware and needs no route. We only route the provider callbacks,
      # the failure endpoint, and the one-time-code exchange.
      get  "auth/google_oauth2/callback" => "omniauth_callbacks#google_oauth2"
      get  "auth/facebook/callback"      => "omniauth_callbacks#facebook"
      get  "auth/entra_id/callback"      => "omniauth_callbacks#entra_id"
      match "auth/failure",              to: "omniauth_callbacks#failure", via: [ :get, :post ]
      post "oauth/exchange"              => "oauth#exchange"

      # QR image rendering (public, no auth)
      match "qr.svg",  to: "qr_images#svg",  via: [ :get, :post ]
      match "qr.png",  to: "qr_images#png",  via: [ :get, :post ]
      match "qr.pdf",  to: "qr_images#pdf",  via: [ :get, :post ]

      # QR codes
      resources :qr_codes do
        member do
          post :duplicate
          post :pause
          post :unpause
          get  :analytics
        end
      end

      # Campaigns
      resources :campaigns

      # Landing pages
      resources :landing_pages do
        member do
          put    :file, action: :attach_file
          delete :file, action: :remove_file
        end
      end

      # Stripe webhook (no auth, raw body required)
      post "webhooks/stripe" => "webhooks#stripe"

      # Billing — JWT-authed
      get  "billing"                 => "billing#show"
      post "checkout"                => "billing#checkout"
      post "billing_portal"          => "billing#billing_portal"
      post "billing/change_plan"     => "billing#change_plan"
      post "billing/cancel_downgrade" => "billing#cancel_downgrade"

      # Invoices — JWT-authed; document routes never expose raw Storage URLs
      resources :invoices, only: [ :index ] do
        member do
          get :document
          get :correction_document
        end
      end

      # Data export
      get "export" => "exports#show"

      # Analytics — CSV must come FIRST so it isn't swallowed by the (.:format) catch-all
      get  "analytics.csv" => "analytics#csv", format: false, defaults: { format: :csv }
      get  "analytics"     => "analytics#show"
    end
  end

  # ── Runtime (public HTML/redirect) ───────────────────────────────────────
  get "/r/:slug"     => "runtime/redirects#show",        as: :qr_redirect
  get "/p/:slug.vcf" => "runtime/landing_pages#vcf",     as: :landing_page_vcf
  get "/p/:slug"     => "runtime/landing_pages#show",    as: :landing_page

  # ── SPA (built SvelteKit app served from public/) ────────────────────────
  # Root and any non-API / non-runtime HTML path fall through to the SPA shell,
  # which then handles client-side routing.
  root to: "spa#index"
  get "*path", to: "spa#index", constraints: lambda { |req|
    req.format.html? &&
      !req.path.start_with?("/api", "/r/", "/p/", "/up", "/rails", "/cable")
  }
end
