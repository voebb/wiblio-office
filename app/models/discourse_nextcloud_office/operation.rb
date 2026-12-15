# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class Operation < ActiveRecord::Base
    self.table_name = "nextcloud_office_operations"
    STATES = %w[
      pending
      file_created
      completed
      failed
      unknown
      publishing
      discarding
      discarded
    ].freeze

    belongs_to :user
    validates :state, inclusion: { in: STATES }
    validates :operation_key, format: { with: RequestPayload::OPERATION_KEY_PATTERN }
    validates :fingerprint, format: { with: /\A[0-9a-f]{64}\z/ }
    validates :file_name, :file_type, :target_path, presence: true

    def self.claim!(user:, payload:, fingerprint:, target_path:, draft_context: nil)
      operation = find_by(user_id: user.id, operation_key: payload.operation_key)
      if operation.nil?
        yield if block_given?
        operation =
          create_or_find_by!(user_id: user.id, operation_key: payload.operation_key) do |record|
            record.assign_attributes(
              fingerprint: fingerprint,
              target_path: target_path,
              file_name: payload.file_name,
              file_type: payload.file_type,
              draft_context: draft_context,
            )
          end
      end
      unless ActiveSupport::SecurityUtils.secure_compare(operation.fingerprint, fingerprint)
        raise RequestError.new(:operation_conflict, status: :conflict)
      end
      operation
    end

    def self.fingerprint(payload, digest:, target: nil)
      fields = [
        payload.file_name,
        payload.file_type,
        digest,
        payload.respond_to?(:share_password) ? payload.share_password : nil,
      ]
      fields << target if target
      OpenSSL::HMAC.hexdigest(
        "SHA256",
        Rails.application.key_generator.generate_key("discourse-nextcloud-office/fingerprint", 32),
        JSON.generate(fields),
      )
    end

    def result
      return nil if state != "completed"

      self.class.encryptor.decrypt_and_verify(encrypted_result, purpose: "office-result")
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise RequestError.new(:operation_unavailable, status: :service_unavailable), cause: nil
    end

    def complete!(share)
      response = {
        success: true,
        operation_key: operation_key,
        url: share.fetch(:url),
        file_name: file_name,
        file_type: file_type,
        has_password: share.fetch(:has_password),
      }
      update!(
        state: "completed",
        completed_at: Time.current,
        error_code: nil,
        encrypted_result: self.class.encryptor.encrypt_and_sign(response, purpose: "office-result"),
      )
      response
    end

    def self.encryptor
      key = Rails.application.key_generator.generate_key("discourse-nextcloud-office/result", 32)
      ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
    end

    def self.purge_completed!
      ids =
        where(state: "completed", draft_context: nil)
          .where("completed_at < ?", 7.days.ago)
          .order(:id)
          .limit(500)
          .pluck(:id)
      where(id: ids, state: "completed").delete_all
    end
  end
end

# == Schema Information
#
# Table name: nextcloud_office_operations
#
#  id                      :bigint           not null, primary key
#  completed_at            :datetime
#  content_verified_at     :datetime
#  draft_context           :jsonb
#  draft_share_fingerprint :string
#  encrypted_result        :text
#  error_code              :string
#  etag                    :text
#  file_name               :string           not null
#  file_type               :string(4)        not null
#  fingerprint             :string(64)       not null
#  operation_key           :string(128)      not null
#  state                   :string           default("pending"), not null
#  target_path             :text             not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  user_id                 :bigint           not null
#
# Indexes
#
#  idx_office_operations_user_key                     (user_id,operation_key) UNIQUE
#  index_nextcloud_office_operations_on_completed_at  (completed_at)
#  index_nextcloud_office_operations_on_target_path   (target_path) UNIQUE
#
