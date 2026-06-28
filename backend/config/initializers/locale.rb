# UI-language axis for the backend (runtime landing pages, paused page, API
# errors, Devise). SEPARATE from region (config/initializers/region.rb, which is
# payment/currency only). Per-instance via ENV — keep in sync with the frontend
# VITE_DEFAULT_LOCALE / VITE_AVAILABLE_LOCALES.
#   skanuj.io → DEFAULT_LOCALE=pl ; qrgenie.io → DEFAULT_LOCALE=en
I18n.available_locales = ENV.fetch("AVAILABLE_LOCALES", "en,pl").split(",").map { |l| l.strip.to_sym }
I18n.default_locale    = ENV.fetch("DEFAULT_LOCALE", "en").to_sym
I18n.enforce_available_locales = true
