require 'rails_helper'

RSpec.describe OauthAuthenticationService do
  def auth_hash(provider: "google_oauth2", uid: "uid-1", email: "person@example.com",
                name: "Jane Doe", email_verified: true)
    OmniAuth::AuthHash.new(
      provider: provider,
      uid: uid,
      info: { email: email, name: name },
      credentials: { "token" => "tok", "refresh_token" => "ref", "expires_at" => 1.hour.from_now.to_i },
      extra: { raw_info: { "email_verified" => email_verified } }
    )
  end

  it "creates a new user and identity for a first-time verified login" do
    user = nil
    expect {
      user = described_class.new(auth_hash(email: "new@example.com", name: "New User")).call
    }.to change(User, :count).by(1).and change(Identity, :count).by(1)

    expect(user.email).to eq("new@example.com")
    expect(user.name).to eq("New User")
    expect(user.jti).to be_present
    identity = user.identities.first
    expect(identity).to have_attributes(provider: "google_oauth2", uid: "uid-1",
                                        email: "new@example.com")
  end

  it "refuses to merge into a pre-existing account with the same email" do
    create(:user, email: "existing@example.com")
    expect {
      described_class.new(auth_hash(email: "existing@example.com")).call
    }.to raise_error(OauthAuthenticationService::AccountExists)
    expect(Identity.count).to eq(0)
  end

  it "refuses to merge even when the existing account already has another provider" do
    existing = create(:user, email: "multi@example.com")
    described_class.new(auth_hash(provider: "google_oauth2", uid: "g-1", email: "multi@example.com")).call \
      rescue OauthAuthenticationService::AccountExists
    # The Google attempt above is blocked too (existing password account); confirm a
    # different provider with the same email is likewise blocked.
    expect {
      described_class.new(auth_hash(provider: "facebook", uid: "f-1", email: "multi@example.com")).call
    }.to raise_error(OauthAuthenticationService::AccountExists)
    expect(existing.identities.count).to eq(0)
  end

  it "returns the same user (no dup identity) when the identity already exists" do
    first = described_class.new(auth_hash(uid: "stable-uid")).call
    expect {
      again = described_class.new(auth_hash(uid: "stable-uid")).call
      expect(again).to eq(first)
    }.to change(User, :count).by(0).and change(Identity, :count).by(0)
  end

  it "normalizes the email (case/whitespace) — a mixed-case match hits the existing user" do
    create(:user, email: "mixed@example.com")
    expect {
      described_class.new(auth_hash(email: "  MiXeD@Example.com ")).call
    }.to raise_error(OauthAuthenticationService::AccountExists)
  end

  it "raises UnverifiedEmail when Google reports the email is not verified" do
    expect {
      described_class.new(auth_hash(email: "unverified@example.com", email_verified: false)).call
    }.to raise_error(OauthAuthenticationService::UnverifiedEmail)
    expect(User.count).to eq(0)
  end

  it "raises MissingEmail when the provider returns no email" do
    expect {
      described_class.new(auth_hash(email: nil)).call
    }.to raise_error(OauthAuthenticationService::MissingEmail)
  end

  it "falls back to the email local-part when the provider gives no name" do
    user = described_class.new(auth_hash(email: "noname@example.com", name: nil)).call
    expect(user.name).to eq("noname")
  end

  it "treats a Facebook identity with a present email as verified" do
    expect {
      described_class.new(auth_hash(provider: "facebook", uid: "fb-1",
                                    email: "fbuser@example.com", email_verified: false)).call
    }.to change(User, :count).by(1)
  end
end
