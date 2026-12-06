# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class DraftPayload < RequestPayload
    attr_reader :draft_key, :operation_key, :share_password, :protected_share

    def initialize(params)
      super(params, %w[draft_key protected_share])
    end

    def validate!
      @draft_key = param_string(:draft_key)
      raise invalid_parameters unless @draft_key.match?(/\A[A-Za-z0-9_-]{1,128}\z/)

      @operation_key = parse_operation_key
      @share_password = parse_share_password
      value = param_string(:protected_share, required: false)
      raise invalid_parameters if [nil, "true", "false"].exclude?(value)
      @protected_share = value == "true"
      self
    end
  end
end
