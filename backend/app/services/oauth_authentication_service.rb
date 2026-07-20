# Resolves an OmniAuth callback into a qrgenie User, creating or linking as needed.
#
# Adapted from the cvadjustee AuthenticationService, with one deliberate hardening:
# we only auto-link an OAuth identity to a pre-existing account when the provider asserts
# the email is verified (see #email_verified?). This blocks the account-takeover vector
# where an attacker asserts a victim's unverified email.
#
# Lookup order:
#   1. Known identity (provider, uid)      -> that user (log in; refresh tokens).
#   2. Existing user with the same email    -> link a new identity (only if verified).
#   3. Otherwise                             -> create a new user + identity.
#
# Raises OauthAuthenticationService::Error (with a #code the SPA can display) on any
# failure so the controller can redirect to /login?oauth_error=<code>.
class OauthAuthenticationService
  class Error < StandardError
    def code = "oauth_failed"
  end

  class MissingEmail < Error
    def code = "email_missing"
  end

  class UnverifiedEmail < Error
    def code = "email_unverified"
  end

  def initialize(auth)
    @auth = auth
  end

  def call
    raise Error if @auth.blank? || @auth.provider.blank? || @auth.uid.blank?

    identity = Identity.find_by(provider: @auth.provider, uid: @auth.uid)
    return refresh_and_return(identity) if identity

    email = normalized_email
    raise MissingEmail if email.blank?
    raise UnverifiedEmail unless email_verified?

    user = User.find_by(email: email) || create_user(email)
    create_identity(user, email)
    user
  end

  private

  # (1) Existing identity: update stored tokens and return the owner.
  def refresh_and_return(identity)
    identity.update(token_attributes)
    identity.user
  end

  def create_user(email)
    User.create!(
      email: email,
      name: resolved_name(email),
      # OAuth-only users never use this password; it satisfies Devise validations.
      password: Devise.friendly_token(32)
      # plan / buyer_type / countrycode fall back to their schema defaults.
    )
    # after_create :set_jti runs here, so the user is immediately JWT-mintable.
  end

  def create_identity(user, email)
    user.identities.create!(token_attributes.merge(
      provider: @auth.provider,
      uid: @auth.uid,
      email: email
    ))
  end

  def token_attributes
    creds = @auth.credentials || {}
    expires_at = creds["expires_at"].presence && Time.at(creds["expires_at"].to_i).utc
    {
      access_token: creds["token"],
      refresh_token: creds["refresh_token"],
      token_expires_at: expires_at
    }
  end

  def normalized_email
    (@auth.info&.email).to_s.downcase.strip.presence
  end

  # `name` is required on User, so this must always resolve to something non-blank.
  # We read raw hash keys (info["name"]) rather than OmniAuth::InfoHash#name, whose magic
  # fallback would otherwise hand us the full email address as the "name".
  def resolved_name(email)
    info = @auth.info || {}
    info["name"].presence ||
      [info["first_name"], info["last_name"]].compact.join(" ").presence ||
      email.split("@").first
  end

  # Only auto-link/create when the provider confirms the email is verified.
  #   - Google: exposes `email_verified` in extra.raw_info.
  #   - Facebook: only returns an email at all once it's confirmed, so presence == verified.
  #   - Entra (work/school or personal via "common"): the mailbox is provider-owned.
  def email_verified?
    case @auth.provider
    when "google_oauth2"
      raw = @auth.extra&.raw_info || {}
      %w[true].include?(raw["email_verified"].to_s)
    when "facebook"
      normalized_email.present?
    when "entra_id"
      true
    else
      false
    end
  end
end
