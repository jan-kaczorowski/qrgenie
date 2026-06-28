class LandingPageSerializer
  include JSONAPI::Serializer
  set_type :landing_page
  attributes :slug, :template, :title, :data, :published, :language, :created_at, :updated_at

  attribute :public_url do |object, params|
    host = params[:host] || "localhost:3000"
    "https://#{host}/p/#{object.slug}"
  end

  attribute :file_url do |object, params|
    if object.file.attached?
      Rails.application.routes.url_helpers.rails_blob_url(
        object.file,
        host: params[:host] || "localhost:3000"
      )
    end
  end

  attribute :file_name do |object|
    object.file.attached? ? object.file.filename.to_s : nil
  end
end
