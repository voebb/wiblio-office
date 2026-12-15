# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # One durable row per Nextcloud Office URL that was imported into a post. It
  # keeps the download metadata for a safe retry; the URL is encrypted and the
  # client never supplies a reference by itself.
  class CollaborationRestore < ActiveRecord::Base
    self.table_name = "nextcloud_office_collaboration_restores"
    STATES = %w[active downloading uploaded restored ended detached conflict end_conflict].freeze
    ACTIVE_STATES = %w[active downloading uploaded restored conflict end_conflict].freeze
    SOURCE_KINDS = %w[unknown template promotion].freeze

    belongs_to :post
    belongs_to :restored_upload, class_name: "Upload", optional: true

    validates :state, inclusion: { in: STATES }
    validates :source_kind, inclusion: { in: SOURCE_KINDS }
    validates :url_digest, format: { with: /\A[0-9a-f]{64}\z/ }
    validates :url_digest, uniqueness: { scope: :post_id }

    def url
      data = decrypted_data
      data.is_a?(Hash) ? data.fetch("url") : data
    end

    def completion_fingerprint
      data = decrypted_data
      data["completion_fingerprint"] if data.is_a?(Hash)
    end

    def complete!(fingerprint)
      update!(
        encrypted_url: self.class.encrypt({ url: url, completion_fingerprint: fingerprint }),
        state: "ended",
        restored_at: Time.current,
        error_code: nil,
      )
    end

    def self.encrypt(value)
      encryptor.encrypt_and_sign(value, purpose: "office-collaboration-url")
    end

    def self.decrypt(value)
      encryptor.decrypt_and_verify(value, purpose: "office-collaboration-url")
    end

    def self.encryptor
      key =
        Rails.application.key_generator.generate_key(
          "discourse-nextcloud-office/collaboration-url",
          32,
        )
      ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
    end

    private

    def decrypted_data
      self.class.decrypt(encrypted_url)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise RequestError.new(:operation_unavailable, status: :service_unavailable), cause: nil
    end
  end
end

# == Schema Information
#
# Table name: nextcloud_office_collaboration_restores
#
#  id                 :bigint           not null, primary key
#  encrypted_url      :text             not null
#  error_code         :string
#  remote_deleted_at  :datetime
#  remote_etag        :text
#  remote_sha256      :string(64)
#  restored_at        :datetime
#  source_kind        :string           default("unknown"), not null
#  state              :string           default("active"), not null
#  target_path        :text
#  url_digest         :string(64)       not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  post_id            :bigint           not null
#  restored_upload_id :bigint
#
# Indexes
#
#  idx_office_restores_post_url  (post_id,url_digest) UNIQUE
#  idx_office_restores_state     (state,updated_at)
#
# Foreign Keys
#
#  fk_rails_...  (post_id => posts.id) ON DELETE => cascade
#
