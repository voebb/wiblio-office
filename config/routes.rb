# frozen_string_literal: true

DiscourseNextcloudOffice::Engine.routes.draw do
  scope defaults: { format: :json } do
    post "documents" => "operations#create_document"
    post "draft-documents" => "operations#prepare_draft"
    post "draft-documents/publish" => "operations#publish_draft"
    post "draft-documents/discard" => "operations#discard_draft"
    post "transfers" => "operations#create_transfer"
    post "upload-transfers" => "operations#create_upload_transfer"
    get "composer-access" => "operations#composer_access"
    get "document-links" => "document_links#mine"
    get "my-documents" => "document_links#personal_documents"
    get "shared-files/:link_id/open" => "document_links#open_shared_file",
        :constraints => {
          link_id: /\d{1,18}/,
        }
    get "draft-document-links" => "document_links#drafts"
    get "categories/:category_id/document-links" => "document_links#category"
    get "categories/:category_id/document-counts" => "document_links#category_counts"
    get "categories/:category_id/documents" => "document_links#category_documents"
    get "posts/:post_id/office-attachments" => "operations#office_attachments"
    post "posts/:post_id/attachment-promotions" => "operations#create_attachment_promotion"
    get "posts/:post_id/office-collaborations" => "operations#office_collaborations"
    post "posts/:post_id/office-collaboration-endings" => "operations#create_collaboration_ending"
    get "operations/:operation_key" => "operations#show"
  end
end

Discourse::Application.routes.draw do
  mount ::DiscourseNextcloudOffice::Engine, at: "/nextcloud-office"
end
