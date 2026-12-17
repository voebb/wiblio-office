# frozen_string_literal: true

module DiscourseNextcloudOffice
  module SiteSettingLabels
    # Admin search skips :site_setting_result. Resolve labels before the locale-independent cache.
    def humanized_names(name)
      return super unless plugins[name.to_sym] == PLUGIN_NAME

      I18n.t("nextcloud_office.setting_labels.#{name}", default: nil) || super
    end

    # The settings filter searches keywords but not the displayed label.
    def keywords(name)
      return super unless plugins[name.to_sym] == PLUGIN_NAME

      super | [humanized_names(name)]
    end
  end
end
