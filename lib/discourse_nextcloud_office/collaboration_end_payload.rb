# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class CollaborationEndPayload < RequestPayload
    attr_reader :url_digest, :expected_version, :expected_raw_digest, :operation_key

    def initialize(params)
      super(params, %w[url_digest expected_version expected_raw_digest post_id id])
    end

    def validate!
      @url_digest = digest_param(:url_digest)
      @expected_version = integer_param(:expected_version)
      @expected_raw_digest = digest_param(:expected_raw_digest)
      @operation_key = parse_operation_key
      self
    end
  end
end
