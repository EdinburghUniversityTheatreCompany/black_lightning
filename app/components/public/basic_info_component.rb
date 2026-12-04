class Public::BasicInfoComponent < ViewComponent::Base
  def initialize(header:, image:, footer: nil, details: [], tagline: nil, admin_site: false)
    @header = header
    @footer = footer
    @image = image
    @details = details
    @tagline = tagline
    @admin_site = admin_site
  end

  private

  def any_details?
    @details.any?
  end

  def show_card_body?
    @tagline.present? || @admin_site
  end
end
