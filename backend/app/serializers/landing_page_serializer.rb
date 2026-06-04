class LandingPageSerializer
  include JSONAPI::Serializer
  set_type :landing_page
  attributes :slug, :template, :title, :data, :published, :created_at, :updated_at

  attribute :public_url do |object, params|
    host = params[:host] || "localhost:3000"
    "https://#{host}/p/#{object.slug}"
  end
end
