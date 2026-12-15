# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # Strict payload for promoting one published attachment occurrence.
  class AttachmentPromotionPayload < RequestPayload
    attr_reader :upload_id,
                :reference_selector,
                :expected_version,
                :expected_raw_digest,
                :share_password,
                :operation_key,
                :file_name,
                :file_type

    def initialize(params)
      super(
        params,
        %w[
          upload_id
          destination
          reference_selector
          expected_version
          expected_raw_digest
          post_id
          id
        ],
      )
    end

    def validate!
      raise invalid_parameters unless param_string(:destination) == "nextcloud"
      id = param_string(:upload_id)
      raise invalid_parameters unless id.match?(/\A[1-9][0-9]{0,17}\z/)
      @upload_id = id.to_i
      @reference_selector = digest_param(:reference_selector)
      @expected_version = integer_param(:expected_version)
      @expected_raw_digest = digest_param(:expected_raw_digest)
      @share_password = parse_share_password
      @operation_key = parse_operation_key
      self
    end

    # The upload is authoritative for format and default display name; the
    # client may only refine the stem of the same format.
    def bind_upload!(upload)
      @file_type =
        begin
          value = param_string(:file_type, required: false)
          if value.nil?
            upload.extension.to_s.downcase
          else
            parse_file_type(allow: OfficeFormat::UPLOAD_FORMATS)
          end
        end
      unless @file_type == upload.extension.to_s.downcase
        raise RequestError.new(:file_extension_mismatch, status: :unsupported_media_type)
      end
      @file_name =
        FileName.normalize(
          param_string(:file_name, required: false) || upload.original_filename,
          format: @file_type,
        )
      self
    end
  end
end
