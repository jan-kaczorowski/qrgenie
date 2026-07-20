# OmniAuth test harness. In test mode the middleware skips the real provider and injects
# the AuthHash we register here, so callback specs never touch the network (per the
# project rule that all specs stub external services).
OmniAuth.config.test_mode = true
OmniAuth.config.logger = Logger.new(File::NULL)

module OmniauthHelpers
  # Register a successful provider response for the given provider key.
  def mock_oauth(provider: :google_oauth2, uid: "uid-123", email: "oauth@example.com",
                 name: "OAuth User", email_verified: true, credentials: {})
    creds = {
      "token" => "access-token",
      "refresh_token" => "refresh-token",
      "expires_at" => 1.hour.from_now.to_i
    }.merge(credentials.transform_keys(&:to_s))

    OmniAuth.config.mock_auth[provider.to_sym] = OmniAuth::AuthHash.new(
      provider: provider.to_s,
      uid: uid,
      info: { email: email, name: name },
      credentials: creds,
      extra: { raw_info: { "email_verified" => email_verified } }
    )
  end

  # Register a failure so hitting the callback routes to the OmniAuth failure endpoint.
  def mock_oauth_failure(provider: :google_oauth2, reason: :invalid_credentials)
    OmniAuth.config.mock_auth[provider.to_sym] = reason
  end

  # The exchange endpoint uses Rails.cache, but test env is configured with :null_store —
  # swap in a real memory store so the one-time code round-trips within the example.
  def with_memory_cache
    original = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    yield
  ensure
    Rails.cache = original
  end
end

RSpec.configure do |config|
  config.include OmniauthHelpers, type: :request
  config.before(:each) { OmniAuth.config.mock_auth.clear }
end
