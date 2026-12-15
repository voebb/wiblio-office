# frozen_string_literal: true

require "digest"
require "tempfile"

module ::DiscourseNextcloudOffice
  class CollaborationEndService
    MAX_SECONDS = 90
    UUID_PREFIX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}-/i

    def initialize(configuration)
      @configuration = configuration
      @client = NextcloudClient.from_configuration(configuration)
    end

    def collaborate(post)
      references(post).map do |entry|
        { url_digest: entry[:digest], url: entry[:url], state: "active" }
      end
    end

    def end_collaboration(user:, post:, payload:)
      authorize!(user, post)
      PostOperationKey.verify!(payload.operation_key, :restore, user:, post:)

      Timeout.timeout(MAX_SECONDS) do
        DistributedMutex.synchronize(
          "office-restore-post:#{post.id}",
          validity: MAX_SECONDS + 10,
        ) do
          post.reload
          authorize!(user.reload, post)
          import_or_replay!(post, user, payload)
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
      if error.error_code == "share_download_unavailable"
        raise RequestError.new(:share_download_unavailable, status: :unprocessable_entity),
              cause: nil
      end
      raise RequestError.new(
              :operation_unknown,
              status: :bad_gateway,
              diagnostic_code: error.error_code,
            ),
            cause: nil
    end

    private

    def references(post)
      OfficeUrl.extract(post.raw.to_s, base_url: @configuration.base_url)
    end

    def import_or_replay!(post, user, payload)
      if !post_matches?(post, payload)
        row =
          CollaborationRestore.find_by(
            post_id: post.id,
            url_digest: payload.url_digest,
            state: "ended",
          )
        upload = row&.restored_upload
        if upload && row.completion_fingerprint == completion_fingerprint(post, user, payload)
          return result(post, row.url, upload)
        end
        raise RequestError.new(:post_changed, status: :conflict)
      end

      entry = references(post).find { |reference| reference[:digest] == payload.url_digest }
      raise RequestError.new(:collaboration_not_available, status: :not_found) if entry.nil?

      row =
        CollaborationRestore.find_or_create_by!(
          post_id: post.id,
          url_digest: entry[:digest],
        ) { |record| record.encrypted_url = CollaborationRestore.encrypt(entry[:url]) }

      # Older rows with a target path used service-account access, not the public share.
      upload = row.restored_upload if row.state == "uploaded" && row.target_path.nil?
      upload ||= download!(entry, row, post.user)

      post.reload
      authorize!(user.reload, post)
      raise RequestError.new(:post_changed, status: :conflict) unless post_matches?(post, payload)
      revise_post!(post, entry, upload, row, user, payload)

      result(post, entry[:url], upload)
    end

    def result(post, url, upload)
      {
        success: true,
        state: "ended",
        url: url,
        file_name: upload.original_filename,
        upload_id: upload.id,
        post_version: post.version,
      }
    end

    def download!(entry, row, upload_owner)
      Tempfile.create("office-import-", binmode: true) do |temp|
        disposition =
          @client.download_public_share(entry[:token], max_bytes: Limits.max_file_bytes) do |chunk|
            temp.write(chunk)
          end
        name = file_name(disposition)
        format = File.extname(name).delete_prefix(".").downcase
        if OfficeFormat::UPLOAD_FORMATS.exclude?(format)
          raise RequestError.new(:unsupported_file_type, status: :unsupported_media_type)
        end

        Limits.assert_upload_allowed!(format, user: upload_owner)
        temp.flush
        PackageValidator.validate!(temp, format: format)
        temp.rewind
        upload = UploadCreator.new(temp, name).create_for(upload_owner.id)
        if !upload&.persisted?
          raise RequestError.new(:restore_failed, status: :unprocessable_entity)
        end

        row.update!(state: "uploaded", restored_upload: upload, target_path: nil)
        upload
      end
    end

    def file_name(disposition)
      name =
        disposition.to_s[/;\s*filename\*=UTF-8''([^;]+)(?:;|\z)/i, 1] ||
          disposition.to_s[/;\s*filename="([^"]+)"/i, 1]
      name = URI::DEFAULT_PARSER.unescape(name.to_s).force_encoding(Encoding::UTF_8)
      if !name.valid_encoding? || name.blank? || name.bytesize > 255 ||
           name.match?(%r{[/\\[:cntrl:]]})
        raise RequestError.new(:unsupported_file_type, status: :unsupported_media_type)
      end
      name.sub(UUID_PREFIX, "")
    end

    def revise_post!(post, entry, upload, row, user, payload)
      raw = post.raw.to_s
      new_raw = raw.dup
      new_raw[entry[:start]...entry[:finish]] = upload.to_markdown

      Post.transaction do
        revised =
          PostRevisor.new(post, post.topic).revise!(
            user,
            { raw: new_raw, edit_reason: I18n.t("nextcloud_office.promotion.restore_edit_reason") },
            expected_raw: raw,
          )
        raise RequestError.new(:post_changed, status: :conflict) unless revised

        row.complete!(completion_fingerprint(post, user, payload))
      end
    end

    def post_matches?(post, payload)
      post.version == payload.expected_version &&
        Digest::SHA256.hexdigest(post.raw.to_s) == payload.expected_raw_digest
    end

    def completion_fingerprint(post, user, payload)
      Digest::SHA256.hexdigest(
        [
          user.id,
          payload.operation_key,
          payload.expected_version,
          payload.expected_raw_digest,
          post.version,
          Digest::SHA256.hexdigest(post.raw.to_s),
        ].join(":"),
      )
    end

    def authorize!(user, post)
      unless AttachmentPromotionService.authorizes?(user, post)
        code =
          (
            if SiteSetting.nextcloud_office_category_moderators_only
              :cloud_action_not_allowed
            else
              :collaboration_not_available
            end
          )
        raise RequestError.new(code, status: :not_found)
      end
    end
  end
end
