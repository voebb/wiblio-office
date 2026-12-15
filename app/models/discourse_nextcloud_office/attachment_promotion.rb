# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # Durable binding between one published attachment reference and its remote
  # copy. It deliberately outlives the short-lived operation journal so a
  # failed post revision can be retried without uploading the file again.
  class AttachmentPromotion < ActiveRecord::Base
    self.table_name = "nextcloud_office_attachment_promotions"
    STATES = %w[pending remote_verified applied conflict].freeze

    belongs_to :post
    belongs_to :upload
    belongs_to :initiated_by_user, class_name: "User"

    validates :state, inclusion: { in: STATES }
    validates :operation_key, format: { with: RequestPayload::OPERATION_KEY_PATTERN }
    validates :reference_selector, format: { with: /\A[0-9a-f]{64}\z/ }
    validates :source_sha1, format: { with: /\A[0-9a-f]{40}\z/ }
    validates :upload_id, numericality: { only_integer: true, greater_than: 0 }
    validates :post_id, uniqueness: { scope: %i[upload_id reference_selector] }

    def self.claim!(post:, upload:, reference_selector:, source_sha1:, user:, operation_key:)
      promotion =
        find_or_initialize_by(
          post_id: post.id,
          upload_id: upload.id,
          reference_selector: reference_selector,
        )
      if promotion.new_record?
        promotion.assign_attributes(
          initiated_by_user_id: user.id,
          source_sha1: source_sha1,
          operation_key: operation_key,
        )
        promotion.save!
      elsif promotion.source_sha1 != source_sha1
        raise RequestError.new(:promotion_conflict, status: :conflict)
      end
      promotion
    end

    def result
      stored_result&.except("share_password_fingerprint")
    end

    def share_password_matches?(password)
      fingerprint = stored_result&.fetch("share_password_fingerprint", nil)
      return if fingerprint.nil?

      ActiveSupport::SecurityUtils.secure_compare(fingerprint, share_password_fingerprint(password))
    end

    def bind_operation!(operation)
      return if operation_key == operation.operation_key

      raise RequestError.new(:promotion_conflict, status: :conflict) if state != "pending"

      update!(operation_key: operation.operation_key)
    end

    def mark_remote_verified!(operation_result, share_password = nil)
      raise RequestError.new(:promotion_conflict, status: :conflict) if state == "applied"

      proof = stored_result
      if proof
        if proof.except("share_password_fingerprint") != operation_result
          raise RequestError.new(:promotion_conflict, status: :conflict)
        end
      else
        proof = operation_result
        if share_password.present?
          proof =
            proof.merge("share_password_fingerprint" => share_password_fingerprint(share_password))
        end
      end

      update!(
        state: "remote_verified",
        error_code: nil,
        remote_verified_at: remote_verified_at || Time.current,
        encrypted_result: self.class.encrypt(proof),
      )
    end

    def mark_applied!(post_version)
      update!(
        state: "applied",
        error_code: nil,
        applied_at: Time.current,
        post_version: post_version,
      )
    end

    def mark_conflict!(error_code)
      update!(state: "conflict", error_code: error_code)
    end

    # A completed promotion whose URL no longer exists in the post is a finished
    # cycle, not a reusable result. Reset it for a fresh copy when the same
    # deduplicated upload is promoted again.
    def reactivate!(operation_key:, user:)
      update!(
        state: "pending",
        operation_key: operation_key,
        initiated_by_user_id: user.id,
        encrypted_result: nil,
        error_code: nil,
        remote_verified_at: nil,
        applied_at: nil,
        post_version: nil,
      )
    end

    def self.encrypt(payload)
      encryptor.encrypt_and_sign(payload, purpose: "office-promotion-result")
    end

    def self.decrypt(ciphertext)
      encryptor.decrypt_and_verify(ciphertext, purpose: "office-promotion-result")
    end

    def self.encryptor
      key =
        Rails.application.key_generator.generate_key(
          "discourse-nextcloud-office/promotion-result",
          32,
        )
      ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
    end

    private

    def stored_result
      return nil if encrypted_result.blank?

      self.class.decrypt(encrypted_result)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise RequestError.new(:operation_unavailable, status: :service_unavailable), cause: nil
    end

    def share_password_fingerprint(password)
      key =
        Rails.application.key_generator.generate_key(
          "discourse-nextcloud-office/promotion-password",
          32,
        )
      OpenSSL::HMAC.hexdigest("SHA256", key, "#{id}:#{password}")
    end
  end
end

# == Schema Information
#
# Table name: nextcloud_office_attachment_promotions
#
#  id                   :bigint           not null, primary key
#  applied_at           :datetime
#  encrypted_result     :text
#  error_code           :string
#  operation_key        :string(128)      not null
#  post_version         :integer
#  reference_selector   :string(64)       not null
#  remote_verified_at   :datetime
#  source_sha1          :string(40)       not null
#  state                :string           default("pending"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  initiated_by_user_id :bigint           not null
#  post_id              :bigint           not null
#  upload_id            :bigint           not null
#
# Indexes
#
#  idx_office_promotions_post_upload  (post_id,upload_id)
#  idx_office_promotions_reference    (post_id,upload_id,reference_selector) UNIQUE
#  idx_office_promotions_state        (state,updated_at)
#
# Foreign Keys
#
#  fk_rails_...  (post_id => posts.id) ON DELETE => cascade
#
