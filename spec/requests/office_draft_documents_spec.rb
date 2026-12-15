# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::OperationsController do
  fab!(:author, :user)
  fab!(:other_user, :user)

  let(:origin) { "https://cloud.example.com" }
  let(:folder) { "PrivateDrafts" }
  let(:endpoint) { "/nextcloud-office/draft-documents" }
  let(:shares_url) { "#{origin}/ocs/v2.php/apps/files_sharing/api/v1/shares" }
  let(:webdav) do
    %r{\A#{Regexp.escape(origin)}/remote.php/dav/files/office-service/#{folder}/[^/]+\.docx\z}
  end
  let(:document) { File.binread(File.expand_path("../../templates/template.docx", __dir__)) }
  let(:request_data) { { operation_key: "draft-docx", draft_key: "new_topic_42" } }

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = origin
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.nextcloud_office_folder = "Discourse"
    SiteSetting.nextcloud_office_private_draft_folder = folder
    stub_request(:get, shares_url).with(query: hash_including(path: "/")).to_return(ocs([]))
    sign_in(author)
  end

  def ocs(data)
    { status: 200, body: { ocs: { meta: { status: "ok", statuscode: 200 }, data: data } }.to_json }
  end

  def prepare
    post endpoint, params: request_data.merge(file_type: "docx", file_name: "Plan.docx")
  end

  def stub_private_upload
    stub_request(:get, shares_url).with(query: hash_including(path: "/#{folder}")).to_return(
      ocs([]),
    )
    stub_request(:put, webdav).to_return(status: 201, headers: { "ETag" => '"draft-etag"' })
  end

  def discard(overrides = {})
    post "#{endpoint}/discard", params: request_data.merge(overrides)
  end

  def publish(overrides = {})
    post "#{endpoint}/publish", params: request_data.merge(overrides)
  end

  it "prepares a private draft once and only its owner and draft can confirm deletion" do
    upload = stub_private_upload
    prepare
    expect(response.status).to eq(200)
    expect(response.parsed_body).not_to have_key("url")
    prepare
    expect(response.status).to eq(200)

    discard(draft_key: "new_topic_43")
    expect(response.status).to eq(409)
    sign_in(other_user)
    discard
    expect(response.status).to eq(404)
    sign_in(author)

    stub_request(:get, shares_url).with(query: hash_including(path: %r{\A/#{folder}/})).to_return(
      ocs([]),
    )
    stub_request(:get, webdav).to_return(
      status: 200,
      body: document,
      headers: {
        "ETag" => '"draft-etag"',
      },
    )
    deletion =
      stub_request(:delete, webdav).with(headers: { "If-Match" => '"draft-etag"' }).to_return(
        status: 204,
      )
    stub_request(:head, webdav).to_return(status: 404)
    2.times do
      discard
      expect(response.status).to eq(200)
    end
    expect(upload).to have_been_requested.once
    expect(deletion).to have_been_requested.once
    expect(WebMock).not_to have_requested(:post, /\A#{shares_url}/)
  end

  it "keeps a draft when an upload may still be running or the Nextcloud target changed" do
    stub_private_upload
    stub_request(:put, webdav).to_timeout
    prepare
    expect(response.status).to eq(502)
    discard
    expect(response.status).to eq(502)

    SiteSetting.nextcloud_office_private_draft_folder = "OtherPrivateDrafts"
    discard
    expect(response.status).to eq(409)
    expect(WebMock).not_to have_requested(:delete, /\A#{origin}/)
  end

  it "refuses to stage a draft in a shared folder" do
    stub_request(:get, shares_url).with(query: hash_including(path: "/#{folder}")).to_return(
      ocs([{ id: "42" }]),
    )

    prepare

    expect(response.status).to eq(503)
    expect(response.parsed_body["error_code"]).to eq("draft_storage_unavailable")
    expect(WebMock).not_to have_requested(:put, webdav)
  end

  it "does not delete a draft whose data or file version changed" do
    stub_private_upload
    prepare
    expect(response.status).to eq(200)
    stub_request(:get, webdav).to_return(
      { status: 200, body: "other file", headers: { "ETag" => '"draft-etag"' } },
      { status: 200, body: document, headers: { "ETag" => '"other-etag"' } },
    )

    2.times do
      discard
      expect(response.status).to eq(409)
    end
    expect(WebMock).not_to have_requested(:delete, webdav)
  end

  it "permanently excludes deletion when a share request has an unknown outcome" do
    stub_private_upload
    prepare
    expect(response.status).to eq(200)
    share = stub_request(:post, shares_url).with(query: { format: "json" }).to_timeout
    publish
    expect(response.status).to eq(502)
    discard
    expect(response.status).to eq(409)
    stub_request(:get, shares_url).with(query: hash_including(path: %r{\A/#{folder}/})).to_return(
      ocs([]),
    )
    publish
    expect(response.status).to eq(502)
    expect(share).to have_been_requested.once
    expect(WebMock).not_to have_requested(:delete, /\A#{origin}/)
  end

  it "requires the password again when publishing a protected draft and replays the same share" do
    stub_private_upload
    post endpoint,
         params:
           request_data.merge(file_type: "docx", file_name: "Plan.docx", protected_share: "true")
    expect(response.status).to eq(200)

    publish

    expect(response.status).to eq(422)
    expect(response.parsed_body["error_code"]).to eq("draft_password_required")
    expect(WebMock).not_to have_requested(:post, /\A#{shares_url}/)

    password = "SyntheticReviewPassword1"
    policy_url = "#{origin}/ocs/v2.php/apps/password_policy/api/v1/validate"
    stub_request(:post, policy_url).with(query: { format: "json" }).to_return(ocs({ passed: true }))
    creation =
      stub_request(:post, shares_url)
        .with(query: { format: "json" })
        .to_return do |request|
          fields = URI.decode_www_form(request.body).to_h
          expect(fields["password"]).to eq(password)
          ocs(
            {
              id: "77",
              path: fields.fetch("path"),
              uid_owner: "office-service",
              item_type: "file",
              share_type: 3,
              permissions: 3,
              password: "redacted",
              url: "#{origin}/s/DraftToken",
              token: "DraftToken",
            },
          )
        end
    publish(share_password: password)
    expect(response.status).to eq(200)
    result = response.parsed_body
    expect(result).to include("has_password" => true)

    publish(share_password: password)
    expect(response.status).to eq(200)
    expect(response.parsed_body).to eq(result)
    expect(creation).to have_been_requested.once
  end

  it "confirms a lost DELETE response by checking that the draft is gone" do
    stub_private_upload
    prepare
    stub_request(:get, shares_url).with(query: hash_including(path: %r{\A/#{folder}/})).to_return(
      ocs([]),
    )
    stub_request(:get, webdav).to_return(
      { status: 200, body: document, headers: { "ETag" => '"draft-etag"' } },
      { status: 404 },
    )
    deletion = stub_request(:delete, webdav).to_timeout
    discard
    expect(response.status).to eq(502)
    publish
    expect(response.status).to eq(409)
    discard
    expect(response.status).to eq(200)
    expect(deletion).to have_been_requested.once
  end

  it "prevents a draft reference from appearing in a published post" do
    sign_in(Fabricate(:admin))
    post "/posts.json",
         params: {
           title: "Test post with a private Office draft",
           raw:
             "These words precede the [Plan](/nextcloud-office/draft-ref/draft-docx) for this post.",
           category: Fabricate(:category).id,
         }

    expect(response.status).to eq(422)
    expect(response.parsed_body["errors"]).to include(
      I18n.t("nextcloud_office.errors.unpublished_draft"),
    )
  end
end
