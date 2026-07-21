# Resolves an OmniAuth callback into a qrgenie User.
#
# Security model — how a callback maps to a user:
#   1. Known identity (provider, uid)  -> log in as that user.
#   2. No identity, email is verified, and NO user owns that email -> create a new user.
#   3. No identity but a user already owns that email -> AccountExists (do NOT merge).
#
# Rule (3) is deliberate. This app has no email confirmation (Devise :confirmable is off),
# so a pre-existing account's email ownership is unproven. Silently linking a verified
# OAuth identity into it would be a pre-hijack vector (an attacker registers the victim's
# email first, then inherits the victim's Google/Microsoft identity). Instead we refuse to
# merge and tell the user to sign in with their original method. Cross-provider linking on
# an authenticated session is future work (a signed-in "connect account" flow).
#
# Raises OauthAuthenticationService::Error (each subclass carries a #code the SPA shows)
# so the controller can redirect to /login?oauth_error=<code>.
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

  class AccountExists < Error
    def code = "account_exists"
  end

  def initialize(auth)
    @auth = auth
  end

  def call
    raise Error if @auth.blank? || @auth.provider.blank? || @auth.uid.blank?

    identity = Identity.find_by(provider: @auth.provider, uid: @auth.uid)
    return identity.user if identity

    email = normalized_email
    raise MissingEmail if email.blank?
    raise UnverifiedEmail unless email_verified?
    raise AccountExists if User.exists?(email: email)

    create_user_with_identity(email)
  rescue ActiveRecord::RecordNotUnique
    resolve_race(email)
  end

  private

  def create_user_with_identity(email)
    ActiveRecord::Base.transaction do
      user = User.create!(
        email: email,
        name: resolved_name(email),
        # OAuth-only users never use this password; it just satisfies Devise validations.
        password: Devise.friendly_token(32)
        # plan / buyer_type / countrycode fall back to their schema defaults.
      )
      # after_create :set_jti runs here, so the user is immediately JWT-mintable.
      user.identities.create!(provider: @auth.provider, uid: @auth.uid, email: email)
      user
    end
  end

  # A concurrent request beat us to the insert. If it created the same identity, log in as
  # its owner; if it merely created a user with this email, surface AccountExists.
  def resolve_race(email)
    identity = Identity.find_by(provider: @auth.provider, uid: @auth.uid)
    return identity.user if identity
    raise AccountExists if email.present? && User.exists?(email: email)

    raise Error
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

  # Only proceed when the provider confirms the email is verified.
  #   - Google: the strategy only puts a verified address in info.email; email_verified is
  #     also exposed in extra.raw_info. We require the explicit flag.
  #   - Facebook: only returns an email at all once it's confirmed, so presence == verified.
  #   - Entra (work/school or personal via "common"): the account is provider-owned. NOTE:
  #     Microsoft documents the email claim as mutable, so we never merge Entra by email
  #     into an existing account — rule (3) blocks that. It's trusted only to create a new,
  #     otherwise-unclaimed account.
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
