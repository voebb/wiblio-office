# frozen_string_literal: true

RSpec.describe "Filter Wiblio Office settings" do
  fab!(:admin)
  let(:plugins) { PageObjects::Pages::AdminPluginsList.new }
  let(:settings) { PageObjects::Pages::AdminSiteSettings.new }

  def check_office_settings(locale)
    enable_current_plugin
    SiteSetting.default_locale = locale.to_s
    admin.update!(locale: locale.to_s)
    sign_in(admin)
    plugins.visit.click_plugin_name(DiscourseNextcloudOffice::PLUGIN_NAME)
    click_link(I18n.t("admin_js.admin.plugins.change_settings_short", locale:))

    expect(page).to have_text(I18n.t!("nextcloud_office.plugin_description", locale:))
    labels = I18n.t!("nextcloud_office.setting_labels", locale:)
    labels.each { |key, label| expect(settings.find_setting(key.to_s)).to have_text(label) }

    settings.type_in_search(labels.fetch(:nextcloud_office_base_url))
    expect(page).to have_no_text(labels.fetch(:nextcloud_office_folder))
    expect(settings).to have_setting("nextcloud_office_base_url")
  end

  it "displays and filters the German setting names" do
    check_office_settings(:de)
  end

  it "displays and filters the English setting names" do
    check_office_settings(:en)
  end
end
