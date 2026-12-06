# frozen_string_literal: true

class AddDraftLifecycleToNextcloudOfficeOperations < ActiveRecord::Migration[8.1]
  def change
    add_column :nextcloud_office_operations, :draft_context, :jsonb
    add_column :nextcloud_office_operations, :draft_share_fingerprint, :string
  end
end
