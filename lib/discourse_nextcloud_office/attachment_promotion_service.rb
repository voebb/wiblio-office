# frozen_string_literal: true

require "digest"

module ::DiscourseNextcloudOffice
  # Promotes exactly one published attachment occurrence: verified remote copy
  # first, then one guarded post revision. The durable promotion row is claimed
  # by source reference, so author and staff share one remote result.
  class AttachmentPromotionService
    MAX_SECONDS = 90

    def initialize(configuration)
      @configuration = configuration
    end

    def promote(user:, post:, payload:)
      authorize!(user, post)
      PostOperationKey.verify!(payload.operation_key, :promotion, user:, post:)
      lock = "office-promotion:#{post.id}:#{payload.upload_id}:#{payload.reference_selector}"
      Timeout.timeout(MAX_SECONDS) do
        DistributedMutex.synchronize(lock, validity: MAX_SECONDS + 10) do
          run_locked(user.reload, post.reload, payload)
        end
      end
    rescue Timeout::Error
      raise RequestError.new(
              :operation_unknown,
              status: :gateway_timeout,
              diagnostic_code: :operation_timeout,
            ),
            cause: nil
    rescue NextcloudError => error
      code = error.error_code == "file_conflict" ? :operation_conflict : :operation_unknown
      status = code == :operation_conflict ? :conflict : :bad_gateway
      raise RequestError.new(code, status: status, diagnostic_code: error.error_code), cause: nil
    end

    def self.inventory(post, user:)
      guardian = user.guardian
      {
        post_version: post.version,
        raw_digest: Digest::SHA256.hexdigest(post.raw.to_s),
        attachments:
          PostAttachmentInventory
            .entries(post)
            .filter_map { |entry| serialize(entry) if guardian.can_see_upload?(entry.upload) },
      }
    end

    def self.authorizes?(user, post)
      CloudActionPolicy.new(user).can_modify_post?(post)
    end

    def self.serialize(entry)
      {
        upload_id: entry.upload.id,
        file_name: entry.file_name,
        file_type: entry.file_type,
        selector: entry.selector,
        occurrence: entry.index + 1,
      }
    end

    private

    def run_locked(user, post, payload)
      authorize!(user, post)
      promotion =
        AttachmentPromotion.find_by(
          post_id: post.id,
          upload_id: payload.upload_id,
          reference_selector: payload.reference_selector,
        )
      if promotion&.state == "applied" && applied_in_post?(promotion, post)
        verify_share_protection!(promotion, promotion.result, user, payload)
        return response(promotion)
      end

      entry = find_entry(post, payload)
      authorize_source!(user, entry.upload)
      payload.bind_upload!(entry.upload)
      verify_post!(post, payload)

      case promotion&.state
      when nil
        promotion =
          AttachmentPromotion.claim!(
            post: post,
            upload: entry.upload,
            reference_selector: payload.reference_selector,
            source_sha1: entry.upload.sha1,
            user: user,
            operation_key: payload.operation_key,
          )
      when "applied"
        promotion.reactivate!(operation_key: payload.operation_key, user: user)
      when "conflict"
        raise RequestError.new(:promotion_conflict, status: :conflict)
      end

      result = promotion.result&.stringify_keys
      if result
        verify_share_protection!(promotion, result, user, payload)
      else
        result = transfer(user, entry, payload).stringify_keys
        promotion.mark_remote_verified!(result, payload.share_password)
      end

      apply_revision!(promotion, user, post, entry, result, payload)
      response(promotion)
    end

    def verify_share_protection!(promotion, result, user, payload)
      password = payload.share_password
      if result["has_password"] == password.present?
        return if password.blank?

        matches = promotion.share_password_matches?(password)
        matches = legacy_share_password_matches?(promotion, result, user, payload) if matches.nil?
        return if matches
      end

      raise RequestError.new(:share_password_conflict, status: :conflict)
    end

    def legacy_share_password_matches?(promotion, result, user, payload)
      operation =
        Operation.find_by(
          user_id: promotion.initiated_by_user_id,
          operation_key: result["operation_key"],
          state: "completed",
        )
      return false unless operation&.result == result

      upload = promotion.upload
      return false unless upload && user.guardian.can_see_upload?(upload)

      payload.bind_upload!(upload)
      UploadSource.open(upload, user: user, format: payload.file_type) do |source|
        digest = Digest::SHA256.file(source.path).hexdigest
        ActiveSupport::SecurityUtils.secure_compare(
          operation.fingerprint,
          Operation.fingerprint(payload, digest: digest),
        )
      end
    end

    def transfer(user, entry, payload)
      UploadSource.open(entry.upload, user: user, format: payload.file_type) do |source|
        OperationRunner.new(@configuration).run(
          user: user,
          payload: payload,
          source: source,
          verify_content: true,
        )
      end
    end

    def apply_revision!(promotion, user, post, entry, result, payload)
      # A remote transfer may outlast the actor's current edit permissions.
      User.uncached do
        authorize!(user.reload, post.reload)
        authorize_source!(user, entry.upload.reload)
      end
      verify_post!(post, payload)

      raw = post.raw.to_s
      start, finish = occurrence_range(raw, entry)
      start, finish = expanded_reference_range(raw, start, finish, entry.upload, post.locale)
      new_raw = replace_with_standalone_url(raw, start, finish, result.fetch("url"))

      revised =
        PostRevisor
          .new(post, post.topic)
          .revise!(
            user,
            { raw: new_raw, edit_reason: I18n.t("nextcloud_office.promotion.edit_reason") },
            expected_raw: raw,
          ) do
            # Persist the applied state in the same transaction as the post revision.
            promotion.mark_applied!(post.version)
          end
      unless revised
        promotion.reload.update!(error_code: "post_changed")
        raise RequestError.new(:post_changed, status: :conflict)
      end
    end

    def occurrence_range(raw, entry)
      text = entry.short_url
      positions = []
      position = raw.index(text)
      while position
        positions << position
        position = raw.index(text, position + text.length)
      end
      start = positions[entry.index]
      raise RequestError.new(:promotion_not_available, status: :not_found) if start.nil?
      [start, start + text.length]
    end

    def expanded_reference_range(raw, start, finish, upload, locale)
      return start, finish unless raw[finish] == ")" && raw[0...start].end_with?("](")

      bracket = raw.rindex("[", start)
      prefix = raw[bracket...start] if bracket
      return start, finish unless prefix&.match?(/\A\[[^\]\n]*\]\(\z/)

      finish += 1
      if prefix.end_with?("|attachment](")
        finish += attachment_size_suffix_length(raw[finish..], upload, locale)
      end
      [bracket, finish]
    end

    def attachment_size_suffix_length(text, upload, locale)
      return 0 unless text.start_with?(" (")

      [locale, I18n.locale, I18n.default_locale].compact.uniq.each do |language|
        next unless I18n.locale_available?(language)

        # The browser renders fractional storage units with one decimal place.
        sizes = [
          ActiveSupport::NumberHelper.number_to_human_size(upload.filesize, locale: language),
          ActiveSupport::NumberHelper.number_to_human_size(
            upload.filesize,
            locale: language,
            precision: 1,
            significant: false,
            strip_insignificant_zeros: false,
          ),
        ]
        sizes.each do |size|
          suffix = " (#{size})"
          return suffix.length if text.start_with?(suffix)
        end
      end
      0
    end

    def replace_with_standalone_url(raw, start, finish, url)
      before = raw[0...start].sub(/\n+\z/, "")
      after = raw[finish..].to_s.sub(/\A\n+/, "")
      "#{before}\n\n#{url}\n\n#{after}"
    end

    def find_entry(post, payload)
      entry =
        PostAttachmentInventory
          .entries(post)
          .find do |candidate|
            candidate.upload.id == payload.upload_id &&
              candidate.selector == payload.reference_selector
          end
      return entry if entry

      raise RequestError.new(:promotion_not_available, status: :not_found)
    end

    def applied_in_post?(promotion, post)
      url = promotion.result&.fetch("url", nil)
      url.present? && linked_in_post?(post, url)
    rescue RequestError, KeyError
      false
    end

    # The stored URL and the post may use different link forms for the same
    # share, for example after the share link migration. Compare the token in
    # that case instead of failing the reuse check and uploading a copy again.
    def linked_in_post?(post, url)
      base_url = SiteSetting.nextcloud_office_base_url
      token = OfficeUrl.token_for(url, base_url: base_url)
      return post.raw.to_s.include?(url) if token.blank?

      OfficeUrl.extract(post.raw.to_s, base_url: base_url).any? { |entry| entry[:token] == token }
    end

    def verify_post!(post, payload)
      digest = Digest::SHA256.hexdigest(post.raw.to_s)
      unless ActiveSupport::SecurityUtils.secure_compare(digest, payload.expected_raw_digest) &&
               post.version == payload.expected_version
        raise RequestError.new(:post_changed, status: :conflict)
      end
    end

    def authorize!(user, post)
      unless self.class.authorizes?(user, post)
        code =
          (
            if SiteSetting.nextcloud_office_category_moderators_only
              :cloud_action_not_allowed
            else
              :promotion_not_available
            end
          )
        raise RequestError.new(code, status: :not_found)
      end
    end

    def authorize_source!(user, upload)
      unless user.guardian.can_see_upload?(upload)
        raise RequestError.new(:promotion_not_available, status: :not_found)
      end
    end

    def response(promotion)
      result = promotion.result.stringify_keys
      result.merge(
        "promotion_state" => promotion.state,
        "post_version" => promotion.post_version || promotion.post.reload.version,
      )
    end
  end
end
