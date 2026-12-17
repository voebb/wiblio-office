# frozen_string_literal: true

# name: discourse-nextcloud-office
# about: Create and transfer Office documents from the composer to Nextcloud.
# version: 0.2.0-rc.1
# authors: Wiblio
# url: https://github.com/voebb/wiblio-office
# required_version: 2026.10.0

# Original by Ralf Stockmann. Further development by enstef.

enabled_site_setting :nextcloud_office_enabled

register_asset "stylesheets/common/nextcloud-office.scss"

# Never let request/parameter logging capture Office credentials or share
# passwords, even if a future parameter name does not match Rails' defaults.
Rails.application.config.filter_parameters += %i[nextcloud_office_app_password share_password]
Rails.application.config.filter_parameters << proc do |_key, value|
  next unless value.is_a?(String) && value.include?("https")

  decoded = URI::DEFAULT_PARSER.unescape(value)
  next unless decoded.valid_encoding? && decoded.include?("https://")

  if DiscourseNextcloudOffice::OfficeUrl.candidates(
       decoded,
       SiteSetting.nextcloud_office_base_url,
     ).any?
    value.replace(ActiveSupport::ParameterFilter::FILTERED)
  end
end

module ::DiscourseNextcloudOffice
  PLUGIN_NAME = "discourse-nextcloud-office"
end

require_relative "lib/discourse_nextcloud_office/engine"

after_initialize do
  metadata.define_singleton_method(:about) { I18n.t("nextcloud_office.plugin_description") }

  reloadable_patch do
    SiteSetting.singleton_class.prepend(DiscourseNextcloudOffice::SiteSettingLabels)
  end

  on(:validate_post) do |post|
    if DiscourseNextcloudOffice::DraftLifecycle::MARKER.match?(post.raw.to_s)
      post.errors.add(:base, I18n.t("nextcloud_office.errors.unpublished_draft"))
    end
  end

  add_to_serializer(:site, :nextcloud_office_ready) do
    DiscourseNextcloudOffice::Configuration.current.ready?
  end

  add_to_serializer(:site, :nextcloud_office_origin) do
    DiscourseNextcloudOffice::Configuration.current.base_url
  end

  TopicView.on_preload do |view|
    user = view.guardian.user
    next if !SiteSetting.nextcloud_office_enabled || user.nil?

    posts = Array(view.posts)
    restricted = SiteSetting.nextcloud_office_category_moderators_only
    if restricted
      policy = DiscourseNextcloudOffice::CloudActionPolicy.new(user, guardian: view.guardian)
      posts = posts.select { |post| policy.can_modify_post?(post, topic: view.topic) }
    elsif !user.staff?
      posts = posts.select { |post| post.user_id == user.id }
    end
    view.set_preloaded_post_data(
      DiscourseNextcloudOffice::PLUGIN_NAME,
      {
        promotable: DiscourseNextcloudOffice::PostAttachmentInventory.promotable_post_ids(posts),
        authorized: restricted ? posts.map(&:id).to_set : nil,
      },
    )
  end

  # Only tell the client to offer the post action when this post has an office
  # attachment and the current user may actually promote it. The endpoint
  # re-checks every rule, so this is visibility, not authorization.
  add_to_serializer(:post, :nextcloud_office_promotable) do
    next false if !SiteSetting.nextcloud_office_enabled
    user = scope.respond_to?(:user) ? scope.user : scope
    next false if user.nil?
    preloaded = topic_view&.preloaded_post_data(DiscourseNextcloudOffice::PLUGIN_NAME)
    if preloaded
      next false if !preloaded[:promotable].include?(object.id)
      preloaded[:authorized].present? ||
        DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object)
    else
      DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object) &&
        DiscourseNextcloudOffice::PostAttachmentInventory.promotable?(object)
    end
  end

  add_to_serializer(:post, :nextcloud_office_collaboration_active) do
    next false if !SiteSetting.nextcloud_office_enabled
    user = scope.respond_to?(:user) ? scope.user : scope
    next false if user.nil?
    authorized =
      topic_view&.preloaded_post_data(DiscourseNextcloudOffice::PLUGIN_NAME)&.dig(:authorized)
    unless if authorized
             authorized.include?(object.id)
           else
             DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object)
           end
      next false
    end

    DiscourseNextcloudOffice::OfficeUrl.linked?(
      object.raw.to_s,
      cooked: object.cooked,
      base_url: SiteSetting.nextcloud_office_base_url,
    )
  end
end
