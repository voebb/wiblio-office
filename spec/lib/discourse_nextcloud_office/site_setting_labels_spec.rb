# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::SiteSettingLabels do
  def office_settings(search: false)
    SiteSetting
      .all_settings(filter_plugin: DiscourseNextcloudOffice::PLUGIN_NAME, basic_attributes: search)
      .index_by { |row| row.fetch(:setting) }
  end

  it "uses the same translated names in the settings page, filter and admin search" do
    enable_current_plugin
    %i[de en].each do |locale|
      I18n.with_locale(locale) do
        settings = office_settings
        search = office_settings(search: true)
        labels = I18n.t!("nextcloud_office.setting_labels")
        expect(settings.keys).to match_array(labels.keys)
        labels.each do |key, label|
          expect(label).to include("Wiblio Office")
          expect(settings.fetch(key)[:humanized_name]).to eq(label)
          expect(settings.fetch(key)[:keywords]).to include(label)
          expect(search.fetch(key)[:humanized_name]).to eq(label)
        end
        expect(settings.fetch(:nextcloud_office_app_password)[:secret]).to be(true)
      end
    end
  end

  it "localizes the switch even when disabled and keeps the locale out of the shared cache" do
    SiteSetting.nextcloud_office_enabled = false
    labels =
      %i[de en de].map do |locale|
        I18n.with_locale(locale) do
          office_settings.fetch(:nextcloud_office_enabled)[:humanized_name]
        end
      end

    expect(labels).to eq(
      ["Wiblio Office aktivieren", "Enable Wiblio Office", "Wiblio Office aktivieren"],
    )
    expect(SiteSetting.humanized_names(:title)).to eq(SiteSetting.humanized_name(:title))
  end
end
