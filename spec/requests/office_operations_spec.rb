# frozen_string_literal: true

RSpec.describe "Office document operations" do
  include OfficePackageHelpers
  include OfficeNextcloudHelpers
  fab!(:user)
  fab!(:other_user, :user)

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.authorized_extensions = "docx|xlsx|pptx|odt|ods|odp"
    stub_office_nextcloud
    sign_in(user)
  end

  after { cleanup_office_packages }

  def create_document(overrides = {})
    post "/nextcloud-office/documents.json",
         params: { file_name: "Plan.docx", file_type: "docx", operation_key: "op-1" }.merge(
           overrides,
         ),
         as: :json
  end

  context "when cloud actions are restricted to category moderators and admins" do
    fab!(:admin)
    fab!(:category)
    fab!(:group)
    fab!(:topic) { Fabricate(:topic, category:) }
    fab!(:second_topic) { Fabricate(:topic, category:) }

    before do
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
      Fabricate(:category_moderation_group, category:, group:)
      group.add(user)
    end

    it "checks the saved topic for the availability hint and the actual request" do
      get "/nextcloud-office/composer-access.json", params: { topic_id: topic.id }
      expect(response.parsed_body).to eq("allowed" => true)

      create_document(category_id: category.id)
      expect(response.status).to eq(403)
      expect(response.parsed_body["error_code"]).to eq("cloud_action_not_allowed")
      expect(a_request(:any, %r{\Ahttps://cloud\.example\.com/})).not_to have_been_made
    end

    it "does not replay a transfer for another topic or after category moderation is revoked" do
      create_document(topic_id: topic.id)
      expect(response.status).to eq(200)
      result = response.parsed_body

      create_document(topic_id: topic.id)
      expect(response.parsed_body).to eq(result)

      create_document(topic_id: second_topic.id)
      expect(response.status).to eq(409)

      group.remove(user)
      create_document(topic_id: topic.id)
      expect(response.status).to eq(403)
      expect(@office_files.size).to eq(1)
      expect(@office_share_id).to eq(1)
    end

    it "allows an admin without a moderation group to use the multipart route only with a topic" do
      sign_in(admin)
      params = {
        file_name: "Plan.docx",
        file_type: "docx",
        operation_key: "admin-multipart",
      }
      path = "/nextcloud-office/transfers.json"
      file = office_fixture_path("upload.docx")

      post path, params: params.merge(file: Rack::Test::UploadedFile.new(file))
      expect(response.status).to eq(403)
      expect(@office_files).to be_empty

      post path, params: params.merge(file: Rack::Test::UploadedFile.new(file), topic_id: topic.id)
      expect(response.status).to eq(200)
      expect(@office_files.size).to eq(1)
    end
  end

  it "creates all three templates and returns the display name with editable links" do
    %w[docx xlsx pptx].each do |format|
      create_document(
        file_name: "Plan.#{format}",
        file_type: format,
        operation_key: "template-#{format}",
      )
      expect(response.status).to eq(200)
      body = response.parsed_body
      expect(body["success"]).to eq(true)
      expect(body["file_name"]).to eq("Plan.#{format}")
      expect(body["url"]).to start_with(
        "https://cloud.example.com/s/",
      )
      expect(response.headers["Cache-Control"]).to include("no-store")
    end
    expect(@office_files.keys.grep(/-Plan\.(docx|xlsx|pptx)\z/).size).to eq(3)
    expect(@office_files.size).to eq(3)
    expect(@office_shares.values.flatten.size).to eq(3)
  end

  it "transfers all six formats without using a template" do
    %w[docx xlsx pptx odt ods odp].each do |format|
      post "/nextcloud-office/transfers.json",
           params: {
             file: Rack::Test::UploadedFile.new(office_fixture_path("upload.#{format}")),
             file_name: "Upload.#{format}",
             file_type: format,
             operation_key: "upload-#{format}",
           }
      expect(response.status).to eq(200)
      expect(response.parsed_body["file_type"]).to eq(format)
      stored = @office_files.find { |path, _| path.end_with?("-Upload.#{format}") }.last
      expect(Digest::SHA256.hexdigest(stored)).to eq(
        Digest::SHA256.file(office_fixture_path("upload.#{format}")).hexdigest,
      )
    end
  end

  it "keeps same-named parallel uploads distinct instead of overwriting" do
    %w[first second].each do |key|
      post "/nextcloud-office/transfers.json",
           params: {
             file: Rack::Test::UploadedFile.new(office_fixture_path("upload.docx")),
             file_name: "Same.docx",
             file_type: "docx",
             operation_key: key,
           }
      expect(response.status).to eq(200)
    end

    expect(@office_files.keys.grep(/-Same\.docx\z/).size).to eq(2)
    expect(@office_files.values.map { |bytes| Digest::SHA256.hexdigest(bytes) }.uniq.size).to eq(1)
    expect(@office_shares.values.flatten.size).to eq(2)
  end

  it "replays completed requests without another mutation and rejects changed passwords" do
    create_document(share_password: "synthetic-password")
    original = response.parsed_body
    create_document(share_password: "synthetic-password")
    expect(response.parsed_body).to eq(original)
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
    create_document(share_password: "different-password")
    expect(response.status).to eq(409)
    expect(response.parsed_body["error_code"]).to eq("operation_conflict")
  end

  it "allows a rejected password to be corrected before reserving a file or operation key" do
    policy_url =
      "https://cloud.example.com/ocs/v2.php/apps/password_policy/api/v1/validate?format=json"
    stub_request(:post, policy_url).with(
      body: { password: "synthetic-rejected", context: "sharing" }.to_json,
    ).to_return(
      status: 200,
      body: office_ocs_envelope(passed: false, reason: "Synthetic upstream detail"),
    )
    accepted =
      stub_request(:post, policy_url).with(
        body: { password: "synthetic-accepted", context: "sharing" }.to_json,
      ).to_return(status: 200, body: office_ocs_envelope(passed: true))

    create_document(share_password: "synthetic-rejected")

    expect(response.status).to eq(422)
    expect(response.parsed_body).to include("error_code" => "share_password_rejected")
    expect(response.body).not_to include("Synthetic upstream detail")
    expect(DiscourseNextcloudOffice::Operation.exists?(user: user, operation_key: "op-1")).to eq(
      false,
    )
    expect(@office_files).to be_empty
    expect(@office_shares).to be_empty

    create_document(share_password: "synthetic-accepted")
    expect(response.status).to eq(200)
    original = response.parsed_body
    expect(original).to include("has_password" => true, "operation_key" => "op-1")

    create_document(share_password: "synthetic-accepted")
    expect(response.parsed_body).to eq(original)
    expect(accepted).to have_been_requested.once
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "keeps normalized name collisions distinct and replays the same normalized request" do
    create_document(file_name: "Projekt\n\nPlan.docx", operation_key: "name-first")
    expect(response.status).to eq(200)
    first = response.parsed_body
    expect(first["file_name"]).to eq("Projekt Plan.docx")

    create_document(file_name: "Projekt\u00A0Plan .docx", operation_key: "name-second")
    expect(response.status).to eq(200)
    expect(response.parsed_body["file_name"]).to eq(first["file_name"])
    expect(response.parsed_body["url"]).not_to eq(first["url"])
    expect(@office_files.keys.grep(/-Projekt Plan\.docx\z/).size).to eq(2)

    create_document(file_name: "Projekt\tPlan.docx", operation_key: "name-first")
    expect(response.parsed_body).to eq(first)
    expect(@office_files.size).to eq(2)
    expect(@office_share_id).to eq(2)
  end

  it "preserves old claims when changed name normalization causes a fingerprint conflict" do
    %w[completed unknown].each do |state|
      key = "old-name-#{state}"
      create_document(file_name: "ProjektPlan.docx", operation_key: key)
      expect(response.status).to eq(200)
      original = response.parsed_body
      operation = DiscourseNextcloudOffice::Operation.find_by!(operation_key: key)
      operation.update!(state: state)
      before = operation.attributes

      create_document(file_name: "Projekt\n\nPlan.docx", operation_key: key)

      expect(response.status).to eq(409)
      expect(response.parsed_body["error_code"]).to eq("operation_conflict")
      expect(operation.reload.attributes).to eq(before)
      expect(operation.result).to eq(original) if state == "completed"
    end
    expect(@office_files.size).to eq(2)
    expect(@office_share_id).to eq(2)
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "returns results only to the operation owner" do
    create_document
    original = response.parsed_body
    get "/nextcloud-office/operations/op-1.json"
    expect(response.parsed_body).to eq(original)
    expect(response.headers["Cache-Control"]).to include("no-store")

    sign_in(other_user)
    get "/nextcloud-office/operations/op-1.json"
    expect(response.status).to eq(404)
    expect(response.body).not_to include(original["url"])
  end

  it "retains the saved canonical URL when replaying an operation from before direct opening" do
    create_document
    operation = DiscourseNextcloudOffice::Operation.last
    old_result = response.parsed_body.merge("url" => "https://cloud.example.com/s/OldStoredToken")
    operation.update!(
      encrypted_result:
        DiscourseNextcloudOffice::Operation.encryptor.encrypt_and_sign(
          old_result,
          purpose: "office-result",
        ),
    )

    @office_files[operation.target_path] = "Collaborative edits to a legacy result"
    before_replay = operation.attributes

    create_document
    expect(response.parsed_body).to eq(old_result)
    expect(operation.reload.attributes).to eq(before_replay)
    expect(operation.content_verified_at).to be_nil
    expect(@office_files.fetch(operation.target_path)).to eq(
      "Collaborative edits to a legacy result",
    )
    get "/nextcloud-office/operations/op-1.json"
    expect(response.parsed_body).to eq(old_result)
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "recovers a PUT committed before its response was lost" do
    create_document
    operation = DiscourseNextcloudOffice::Operation.last
    original = response.parsed_body
    operation.update!(state: "unknown", encrypted_result: nil, completed_at: nil)

    create_document

    expect(response.parsed_body).to eq(original)
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "handles a real transport timeout after PUT commit without another PUT" do
    calls = 0
    stub_request(:put, %r{/remote.php/dav/files/office-service/}).to_return do |request|
      calls += 1
      path =
        URI::DEFAULT_PARSER.unescape(
          request.uri.path.delete_prefix("/remote.php/dav/files/office-service"),
        )
      @office_files[path] = request.body
      raise Net::ReadTimeout, "synthetic lost response"
    end

    create_document
    expect(response.status).to eq(502)
    expect(DiscourseNextcloudOffice::Operation.last.state).to eq("unknown")
    create_document
    expect(response.status).to eq(200)
    expect(calls).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "keeps malformed share responses unresolved without publishing or deleting" do
    share_password = "synthetic-password"
    invalid_url = "https://cloud.example.com/s/SyntheticPrivateLink"
    stub_request(:post, %r{/ocs/v2.php/apps/files_sharing/api/v1/shares}).to_return(
      status: 200,
      body: office_ocs_envelope({ "url" => invalid_url }),
    )
    logger = track_log_messages { create_document(share_password:) }
    expect(response.status).to eq(502)
    expect(response.body).not_to include(invalid_url, "invalid_share_response", "operation_id")
    operation = DiscourseNextcloudOffice::Operation.last
    expect(operation.state).to eq("file_created")
    correlation_id = response.parsed_body.fetch("correlation_id")
    warnings = logger.warnings.grep(/\[Nextcloud Office\]/)
    expect(warnings).to contain_exactly(
      a_string_including(
        "correlation_id=#{correlation_id}",
        "action=create_document",
        "diagnostic_code=invalid_share_response",
        "operation_id=#{operation.id}",
      ),
    )
    expect(warnings.join).not_to include(share_password, invalid_url, operation.target_path)
    expect(@office_files.size).to eq(1)
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "recovers a lost share response by lookup without creating another share" do
    create_document(share_password: "synthetic-password")
    operation = DiscourseNextcloudOffice::Operation.last
    original = response.parsed_body
    operation.update!(state: "file_created", encrypted_result: nil, completed_at: nil)

    create_document(share_password: "synthetic-password")

    expect(response.parsed_body).to eq(original)
    expect(@office_share_id).to eq(1)
  end

  it "recovers a share committed before a real transport timeout" do
    calls = 0
    stub_request(:post, %r{/ocs/v2.php/apps/files_sharing/api/v1/shares}).to_return do |request|
      calls += 1
      fields = URI.decode_www_form(request.body).to_h
      @office_shares[fields.fetch("path")] = [
        {
          "id" => "42",
          "path" => fields.fetch("path"),
          "uid_owner" => "office-service",
          "item_type" => "file",
          "share_type" => 3,
          "permissions" => 3,
          "password" => "redacted",
          "token" => "RecoveredToken",
          "url" => "https://cloud.example.com/s/RecoveredToken",
        },
      ]
      raise Net::ReadTimeout, "synthetic lost share response"
    end
    create_document(share_password: "synthetic-password")
    expect(response.status).to eq(502)
    expect(response.body).not_to include("RecoveredToken")

    create_document(share_password: "synthetic-password")

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).to eq("https://cloud.example.com/s/RecoveredToken")
    expect(calls).to eq(1)
  end

  it "keeps an altered remote document instead of overwriting or deleting it" do
    create_document
    operation = DiscourseNextcloudOffice::Operation.last
    operation.update!(state: "unknown", encrypted_result: nil, completed_at: nil)
    @office_files[operation.target_path] = "edited by someone else"

    create_document

    expect(response.status).to eq(409)
    expect(@office_files[operation.target_path]).to eq("edited by someone else")
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "retains the original upload on rejection, with no remote file or template fallback" do
    post "/nextcloud-office/transfers.json",
         params: {
           file_name: "Missing.docx",
           file_type: "docx",
           operation_key: "missing-file",
         },
         as: :json
    expect(response.status).to eq(400)
    expect(@office_files).to be_empty
  end
end
