class AddLanguageToLandingPages < ActiveRecord::Migration[8.0]
  def change
    add_column :landing_pages, :language, :string
  end
end
