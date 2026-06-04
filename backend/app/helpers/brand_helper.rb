module BrandHelper
  def brand_name
    Rails.application.config.x.brand_name
  end

  def brand_domain
    Rails.application.config.x.brand_domain
  end
end
