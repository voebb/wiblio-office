# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::DocumentLinksController do
  fab!(:user) { Fabricate(:user, trust_level: 1, refresh_auto_groups: true) }
  fab!(:other_user) { Fabricate(:user, trust_level: 1, refresh_auto_groups: true) }
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category: category, user: user) }
  fab!(:first_post) { Fabricate(:post, topic: topic, user: user) }

  let(:origin) { "https://cloud.example.com" }
  let(:share) { "#{origin}/s/example-share" }

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = origin
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
  end

  def linked_post(topic:, user:, raw:)
    Fabricate(:post, topic: topic, user: user, raw: raw).tap { |post| TopicLink.extract_from(post) }
  end

  def attachment_post(upload, topic: self.topic, author: user)
    post = Fabricate(:post, topic: topic, user: author, raw: "Attachment: #{upload.to_markdown}")
    UploadReference.find_or_create_by!(target: post, upload: upload)
    post
  end

  def save_draft(user, key, reply)
    Draft.set(user, key, 0, { title: "Saved document", reply: reply }.to_json)
  end

  describe "#mine" do
    it "requires a session" do
      get "/nextcloud-office/document-links.json"
      expect(response.status).to eq(403)
    end

    it "finds links in the current user's posts and reflects edits" do
      sign_in(user)
      own = linked_post(topic: topic, user: user, raw: "[Office document](#{share})")
      linked_post(topic: topic, user: other_user, raw: "[Same document](#{share})")
      linked_post(topic: topic, user: user, raw: "Example only: `#{share}`")

      get "/nextcloud-office/document-links.json"
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents")).to contain_exactly(
        a_hash_including("post_url" => own.relative_url, "link_label" => "Office document"),
      )
      expect(response.body).not_to include(share)

      PostRevisor.new(own).revise!(user, { raw: "I removed the Office document." })

      get "/nextcloud-office/document-links.json"
      expect(response.parsed_body.fetch("documents")).to be_empty
    end

    it "includes a onebox and omits the same link when its only occurrence is inside a quote" do
      sign_in(user)
      onebox = <<~HTML
        <aside class="onebox" data-onebox-src="#{share}">
          <a href="#{share}">Remote onebox title</a>
        </aside>
      HTML
      own = Fabricate(:post, topic: topic, user: user, raw: share, cooked: onebox)
      quoted =
        Fabricate(
          :post,
          topic: topic,
          user: user,
          raw: "I quoted a shared document.",
          cooked: "<aside class='quote'>#{onebox}</aside>",
        )
      TopicLink.extract_from(own)
      TopicLink.extract_from(quoted)

      get "/nextcloud-office/document-links.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents")).to contain_exactly(
        a_hash_including("post_id" => own.id, "link_label" => nil),
      )
    end

    it "paginates without repeating entries" do
      sign_in(user)
      raw = 26.times.map { |index| "[Document #{index}](#{share}-#{index})" }.join("\n\n")
      linked_post(topic: topic, user: user, raw: raw)

      get "/nextcloud-office/document-links.json"
      first_page = response.parsed_body

      get "/nextcloud-office/document-links.json",
          params: {
            before: first_page.fetch("next_before"),
          }
      next_page = response.parsed_body

      expect(first_page.fetch("documents").size).to eq(25)
      expect(next_page.fetch("documents").size).to eq(1)
      expect(next_page.fetch("next_before")).to be_nil
      expect(
        (first_page.fetch("documents") + next_page.fetch("documents"))
          .pluck("reference_id")
          .uniq
          .size,
      ).to eq(26)
    end
  end

  describe "#personal_documents" do
    let(:endpoint) { "/nextcloud-office/my-documents.json" }

    it "requires a session" do
      get endpoint

      expect(response.status).to eq(403)
    end

    it "groups only the current user's visible shares" do
      sign_in(user)
      first = linked_post(topic: topic, user: user, raw: "[Plan.docx](#{share})")
      second = linked_post(topic: topic, user: user, raw: share)
      linked_post(topic: topic, user: other_user, raw: "[Another mention](#{share})")
      linked_post(topic: topic, user: other_user, raw: "[Separate document](#{share}-other)")
      restricted = Fabricate(:private_category, group: Fabricate(:group))
      restricted_topic = Fabricate(:topic, category: restricted, user: user)
      linked_post(topic: restricted_topic, user: user, raw: "[Restricted](#{share}-restricted)")
      save_draft(user, Draft::NEW_TOPIC, "[Draft document](#{share}-draft)")

      get endpoint, params: { user_id: other_user.id }

      expect(response.status).to eq(200)
      document = response.parsed_body.fetch("documents").sole
      expect(document).to include("title" => "Plan.docx", "file_type" => "docx")
      expect(document.fetch("posts").pluck("post_url")).to eq(
        [first.relative_url, second.relative_url],
      )
      expect(response.body).not_to include(share)
    end

    it "paginates grouped shares without repeating a share" do
      sign_in(user)
      earlier = linked_post(topic: topic, user: user, raw: "[First mention](#{share})")
      raw = 25.times.map { |index| "[Document #{index}](#{share}-#{index})" }.join("\n\n")
      linked_post(topic: topic, user: user, raw: raw)
      latest = linked_post(topic: topic, user: user, raw: "[Latest mention](#{share})")

      get endpoint

      first_page = response.parsed_body
      expect(first_page.fetch("documents").first.fetch("posts").pluck("post_id")).to eq(
        [earlier.id, latest.id],
      )

      get endpoint, params: { before: first_page.fetch("next_before") }

      next_page = response.parsed_body
      expect(next_page.fetch("documents").size).to eq(1)
      expect(next_page.fetch("next_before")).to be_nil
      expect(
        (first_page.fetch("documents") + next_page.fetch("documents"))
          .pluck("reference_id")
          .uniq
          .size,
      ).to eq(26)
    end
  end

  describe "shared file sources" do
    let(:personal_path) { "/nextcloud-office/my-documents.json" }
    let(:category_path) { "/nextcloud-office/categories/#{category.id}/documents.json" }

    before { SiteSetting.authorized_extensions = "docx|xlsx|pptx|pdf|png" }

    it "groups all four attachment formats with the current user's visible sources" do
      sign_in(user)
      own_uploads =
        %w[docx xlsx pptx pdf].map do |format|
          Fabricate(:upload, original_filename: "Example.Q4.#{format.upcase}", extension: format)
        end
      own_posts = own_uploads.map { |upload| attachment_post(upload) }
      repeat = attachment_post(own_uploads.last)
      another_author = attachment_post(own_uploads.last, author: other_user)
      unrelated = Fabricate(:upload, original_filename: "Artwork.png", extension: "png")
      attachment_post(unrelated)
      foreign = Fabricate(:upload, original_filename: "Other.pdf", extension: "pdf")
      attachment_post(foreign, author: other_user)
      restricted_topic =
        Fabricate(:topic, category: Fabricate(:private_category, group: Fabricate(:group)))
      private_upload = Fabricate(:upload, original_filename: "Secret.pdf", extension: "pdf")
      attachment_post(private_upload, topic: restricted_topic)

      get personal_path

      expect(response.status).to eq(200)
      files = response.parsed_body.fetch("documents")
      expect(files.pluck("source", "file_type")).to contain_exactly(
        %w[upload docx],
        %w[upload xlsx],
        %w[upload pptx],
        %w[upload pdf],
      )
      pdf = files.find { |file| file.fetch("file_type") == "pdf" }
      expect(pdf).to include("title" => "Example.Q4.PDF", "open_path" => nil)
      expect(pdf.fetch("posts").pluck("post_id")).to eq([own_posts.last.id, repeat.id])
      expect(response.body).not_to include(own_uploads.last.url, private_upload.original_filename)

      get category_path

      files = response.parsed_body.fetch("documents")
      pdf = files.find { |file| file["title"] == "Example.Q4.PDF" }
      expect(pdf.fetch("posts").pluck("post_id")).to eq(
        [own_posts.last.id, repeat.id, another_author.id],
      )
      expect(files.pluck("title")).to include("Other.pdf")
    end

    it "omits deleted attachments, stale references, quotes, and uploads with inaccessible ACLs" do
      sign_in(user)
      upload = Fabricate(:upload, original_filename: "Old.pdf", extension: "pdf")
      deleted_post = attachment_post(upload)
      deleted_post.trash!
      stale_post = Fabricate(:post, topic: topic, user: user, raw: "The attachment was removed.")
      UploadReference.find_or_create_by!(target: stale_post, upload: upload)
      quoted_post = Fabricate(:post, topic: topic, user: user, raw: "> #{upload.to_markdown}")
      UploadReference.find_or_create_by!(target: quoted_post, upload: upload)

      restricted =
        Fabricate(:topic, category: Fabricate(:private_category, group: Fabricate(:group)))
      access_post = Fabricate(:post, topic: restricted)
      secure_upload =
        Fabricate(
          :upload,
          original_filename: "Private.pdf",
          extension: "pdf",
          secure: true,
          access_control_post: access_post,
        )
      attachment_post(secure_upload)

      get category_path

      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents")).to be_empty
    end

    it "paginates a mix of uploads and repeated shares without duplicates" do
      sign_in(user)
      first = linked_post(topic: topic, user: user, raw: "[Original name.docx](#{share})")
      xlsx = Fabricate(:upload, original_filename: "Month.xlsx", extension: "xlsx")
      attachment_post(xlsx)
      raw = 23.times.map { |index| "[Document #{index}](#{share}-#{index})" }.join("\n\n")
      linked_post(topic: topic, user: user, raw: raw)
      pdf = Fabricate(:upload, original_filename: "Notes.pdf", extension: "pdf")
      attachment_post(pdf)
      repeat = linked_post(topic: topic, user: user, raw: "[Latest name.docx](#{share})")

      get category_path

      first_page = response.parsed_body
      files = first_page.fetch("documents")
      expect(files.size).to eq(25)
      expect(files.first.fetch("posts").pluck("post_id")).to eq([first.id, repeat.id])
      expect(files.pluck("source")).to include("nextcloud", "upload")

      get category_path, params: { before: first_page.fetch("next_before") }

      second_page = response.parsed_body
      expect(second_page.fetch("documents").sole).to include("title" => "Month.xlsx")
      expect(second_page.fetch("next_before")).to be_nil
      expect((files + second_page.fetch("documents")).pluck("reference_id").uniq.size).to eq(26)
    end

    it "opens a current visible share without returning its URL in the list" do
      sign_in(user)
      post = linked_post(topic: topic, user: user, raw: "[Monthly report.docx](#{share})")

      get personal_path

      expect(response.body).not_to include(share)
      file = response.parsed_body.fetch("documents").sole
      expect(file).to include("source" => "nextcloud", "open_path" => a_string_starting_with("/"))
      open_path = file.fetch("open_path")

      get open_path

      expect(response).to have_http_status(:found)
      expect(response.location).to eq(share)
      expect(response.headers["Cache-Control"]).to include("no-store")

      post.update_columns(cooked: "<p>The share was removed from the post.</p>")
      get open_path

      expect(response).to have_http_status(:not_found)
      expect(response.location).to be_nil
    end

    it "checks the current reader's category access when opening a share" do
      group = Fabricate(:group, users: [user])
      restricted = Fabricate(:private_category, group: group)
      restricted_topic = Fabricate(:topic, category: restricted, user: user)
      linked_post(topic: restricted_topic, user: user, raw: "[Private file.docx](#{share})")
      sign_in(user)

      get "/nextcloud-office/categories/#{restricted.id}/documents.json"

      open_path = response.parsed_body.fetch("documents").sole.fetch("open_path")
      sign_in(other_user)
      get open_path

      expect(response).to have_http_status(:not_found)
      expect(response.location).to be_nil
    end
  end

  describe "#category" do
    it "keeps the existing flat list of category references" do
      sign_in(user)
      reply = linked_post(topic: topic, user: other_user, raw: "[Office document](#{share})")

      get "/nextcloud-office/categories/#{category.id}/document-links.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents").sole).to include(
        "post_url" => reply.relative_url,
        "link_label" => "Office document",
      )
    end
  end

  describe "#category_counts" do
    let(:path) { "/nextcloud-office/categories/#{category.id}/document-counts.json" }

    it "requires a session and access to the parent" do
      get path
      expect(response.status).to eq(403)
      sign_in(user)
      private_parent = Fabricate(:private_category, group: Fabricate(:group))
      get "/nextcloud-office/categories/#{private_parent.id}/document-counts.json"
      expect(response.status).to eq(404)
    end

    it "counts each document once per visible child, including forum attachments" do
      SiteSetting.authorized_extensions = "pdf|jpg|png"
      sign_in(user)
      child = Fabricate(:category, parent_category: category)
      sibling = Fabricate(:category, parent_category: category)
      hidden = Fabricate(:private_category, parent_category: category, group: Fabricate(:group))
      child_topic = Fabricate(:topic, category: child)
      [
        topic,
        child_topic,
        child_topic,
        Fabricate(:topic, category: sibling),
        Fabricate(:topic, category: hidden),
      ].each { |source| linked_post(topic: source, user:, raw: "[Shared](#{share})") }
      upload = Fabricate(:upload, original_filename: "Minutes.pdf", extension: "pdf")
      2.times { attachment_post(upload, topic: child_topic) }
      linked_post(topic: child_topic, user:, raw: "[Hidden](#{origin}/s/not-shown)").update!(
        hidden: true,
      )
      linked_post(
        topic: Fabricate(:topic, category: child, visible: false),
        user:,
        raw: "[Unlisted](#{origin}/s/unlisted)",
      )

      get path

      expect(response.status).to eq(200)
      expect(response.parsed_body).to eq("counts" => { child.id.to_s => 2, sibling.id.to_s => 1 })
    end
  end

  describe "#category_documents" do
    it "uses distinct file names from unlabelled Office previews in the same post" do
      sign_in(user)
      other_share = "#{origin}/s/second-document"
      cooked = <<~HTML
        <aside class="onebox allowlistedgeneric" data-onebox-src="#{share}">
          <header class="source"><a href="#{share}">Nextcloud</a></header>
          <article class="onebox-body">
            <h3><a href="#{share}">3bc69e6a-6fd3-4240-ba26-6e7bc900078d-Protokoll.docx</a></h3>
          </article>
        </aside>
        <aside class="onebox allowlistedgeneric" data-onebox-src="#{other_share}">
          <article class="onebox-body">
            <h3><a href="#{other_share}">Finanzen.XLSX</a></h3>
          </article>
        </aside>
      HTML
      post =
        Fabricate(
          :post,
          topic: topic,
          user: user,
          raw: "#{share}\n\n#{other_share}",
          cooked: cooked,
        )
      TopicLink.extract_from(post)

      get "/nextcloud-office/categories/#{category.id}/documents.json"

      expect(response.status).to eq(200)
      expect(
        response.parsed_body.fetch("documents").pluck("title", "file_type"),
      ).to contain_exactly(%w[Protokoll.docx docx], %w[Finanzen.XLSX xlsx])
    end

    it "uses a filename placeholder for a bare share without a preview" do
      sign_in(user)
      linked_post(topic: topic, user: user, raw: share)

      get "/nextcloud-office/categories/#{category.id}/documents.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents").sole).to include(
        "title" => I18n.t("nextcloud_office.category_documents.filename_unavailable"),
        "file_type" => nil,
      )
    end

    context "when the system user shares a file" do
      before do
        sign_in(user)
        SiteSetting.logo_small = Fabricate(:upload)
        SiteSetting.logo_small_dark = Fabricate(:upload)
        linked_post(topic: topic, user: Discourse.system_user, raw: share)
      end

      it "includes a dark logo only for the system avatar" do
        SiteSetting.use_site_small_logo_as_system_avatar = true
        linked_post(topic: topic, user: user, raw: share)

        get "/nextcloud-office/categories/#{category.id}/documents.json"

        authors = response.parsed_body.fetch("documents").sole.fetch("authors")
        expect(authors).to contain_exactly(
          {
            "username" => Discourse.system_user.username,
            "avatar_template" => Discourse.system_user.avatar_template,
            "dark_avatar_template" => Discourse.store.cdn_url(SiteSetting.logo_small_dark.url),
          },
          { "username" => user.username, "avatar_template" => user.avatar_template },
        )
      end

      it "keeps the normal avatar when the small logo is disabled" do
        SiteSetting.use_site_small_logo_as_system_avatar = false

        get "/nextcloud-office/categories/#{category.id}/documents.json"

        author = response.parsed_body.fetch("documents").sole.fetch("authors").sole
        expect(author).not_to have_key("dark_avatar_template")
        expect(author.fetch("avatar_template")).to eq(Discourse.system_user.avatar_template)
      end
    end

    it "includes only visible descendants when requested and keeps their category badges" do
      sign_in(user)
      parent_post = linked_post(topic: topic, user: user, raw: "[In the parent](#{share})")
      child = Fabricate(:category, parent_category: category)
      child_topic = Fabricate(:topic, category: child)
      child_post =
        linked_post(topic: child_topic, user: other_user, raw: "[In a subcategory](#{share})")
      private_child =
        Fabricate(:private_category, parent_category: category, group: Fabricate(:group))
      private_topic = Fabricate(:topic, category: private_child)
      linked_post(
        topic: private_topic,
        user: other_user,
        raw: "[In a restricted subcategory](#{share})",
      )
      endpoint = "/nextcloud-office/categories/#{category.id}/documents.json"

      get endpoint, params: { include_subcategories: "true" }

      expect(response.status).to eq(200)
      sources = response.parsed_body.fetch("documents").sole.fetch("posts")
      expect(sources.pluck("post_id")).to contain_exactly(parent_post.id, child_post.id)
      expect(sources.pluck("category").pluck("id", "name")).to contain_exactly(
        [category.id, category.name],
        [child.id, child.name],
      )

      get endpoint, params: { include_subcategories: "false" }

      expect(response.parsed_body.fetch("documents").sole.fetch("posts").pluck("post_id")).to eq(
        [parent_post.id],
      )
    end

    it "returns visible replies in that category and identifies alternate URLs to the same share" do
      sign_in(user)
      direct = "#{origin}/index.php/apps/richdocuments/public?shareToken=example-share"
      reply = linked_post(topic: topic, user: other_user, raw: "[Office document](#{share})")
      reply.update!(created_at: 2.days.ago.change(usec: 0))
      alternate = linked_post(topic: topic, user: user, raw: "[Office document](#{direct})")
      repeated = linked_post(topic: topic, user: other_user, raw: "[Same document](#{share})")
      unlisted = Fabricate(:topic, category: category, visible: false)
      linked_post(topic: unlisted, user: other_user, raw: "[Unlisted](#{share})")
      hidden = linked_post(topic: topic, user: other_user, raw: "[Hidden](#{share})")
      hidden.update!(hidden: true)
      child = Fabricate(:category, parent_category: category)
      child_topic = Fabricate(:topic, category: child)
      linked_post(topic: child_topic, user: other_user, raw: "[Subcategory](#{share})")

      get "/nextcloud-office/categories/#{category.id}/documents.json"

      expect(response.status).to eq(200)
      document = response.parsed_body.fetch("documents").sole
      expect(document.fetch("posts").pluck("post_url")).to eq(
        [reply.relative_url, alternate.relative_url, repeated.relative_url],
      )
      expect(document.fetch("authors").pluck("username")).to contain_exactly(
        user.username,
        other_user.username,
      )
      expect(Time.iso8601(document.fetch("created_at"))).to eq(reply.created_at)
      expect(response.body).not_to include(share, direct)
    end

    it "includes all visible posts for a share on its first page and lists the share only once" do
      sign_in(user)
      earlier = linked_post(topic: topic, user: user, raw: "[Earlier mention](#{share})")
      raw = 25.times.map { |index| "[Document #{index}](#{share}-#{index})" }.join("\n\n")
      linked_post(topic: topic, user: user, raw: raw)
      latest = linked_post(topic: topic, user: other_user, raw: "[Latest mention](#{share})")
      endpoint = "/nextcloud-office/categories/#{category.id}/documents.json"

      get endpoint
      first_page = response.parsed_body
      expect(first_page.fetch("documents").first.fetch("posts").pluck("post_id")).to eq(
        [earlier.id, latest.id],
      )

      get endpoint, params: { before: first_page.fetch("next_before") }
      next_page = response.parsed_body
      expect(next_page.fetch("documents").size).to eq(1)
      expect(next_page.fetch("next_before")).to be_nil
      expect(
        (first_page.fetch("documents") + next_page.fetch("documents"))
          .pluck("reference_id")
          .uniq
          .size,
      ).to eq(26)
    end

    it "follows a topic that moves to a different category" do
      sign_in(user)
      entry = linked_post(topic: topic, user: other_user, raw: "[Office document](#{share})")
      destination = Fabricate(:category)
      topic.update!(category: destination)

      get "/nextcloud-office/categories/#{category.id}/documents.json"
      expect(response.parsed_body.fetch("documents")).to be_empty

      get "/nextcloud-office/categories/#{destination.id}/documents.json"
      expect(response.parsed_body.fetch("documents").sole.fetch("posts").pluck("post_url")).to eq(
        [entry.relative_url],
      )
    end

    it "checks current access to a restricted category even if the viewer wrote the post" do
      group = Fabricate(:group)
      restricted = Fabricate(:private_category, group: group)
      restricted_topic = Fabricate(:topic, category: restricted, user: user)
      entry = linked_post(topic: restricted_topic, user: user, raw: "[Private document](#{share})")
      group.add(user)
      sign_in(user)

      get "/nextcloud-office/categories/#{restricted.id}/documents.json"
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents").sole.fetch("posts").pluck("post_id")).to eq(
        [entry.id],
      )

      group.remove(user)

      get "/nextcloud-office/categories/#{restricted.id}/documents.json"
      expect(response.status).to eq(404)

      get "/nextcloud-office/document-links.json"
      expect(response.parsed_body.fetch("documents")).to be_empty
    end
  end

  describe "#drafts" do
    it "offers a next page when the first page contains no Office drafts" do
      sign_in(user)
      save_draft(user, "new_topic", "[Office document](#{share})")
      25.times { |index| save_draft(user, "new_topic_#{index}", "Text without an Office link.") }

      get "/nextcloud-office/draft-document-links.json"
      expect(response.parsed_body).to eq("drafts" => [], "next_offset" => 25)

      get "/nextcloud-office/draft-document-links.json", params: { offset: 25 }
      expect(response.parsed_body.fetch("drafts").pluck("draft_key")).to eq(["new_topic"])
      expect(response.parsed_body.fetch("next_offset")).to be_nil
    end

    it "omits a saved reply after the author loses access to the topic" do
      group = Fabricate(:group)
      restricted = Fabricate(:private_category, group: group)
      restricted_topic = Fabricate(:topic, category: restricted)
      draft_key = "topic_#{restricted_topic.id}"
      group.add(user)
      sign_in(user)
      save_draft(user, draft_key, "[Office document](#{share})")

      get "/nextcloud-office/draft-document-links.json"
      expect(response.parsed_body.fetch("drafts").pluck("draft_key")).to eq([draft_key])

      group.remove(user)

      get "/nextcloud-office/draft-document-links.json"
      expect(response.parsed_body.fetch("drafts")).to be_empty
    end

    it "finds an own saved link and an own private document without exposing either link" do
      sign_in(user)
      marker = "/nextcloud-office/draft-ref/own-private-document"
      DiscourseNextcloudOffice::Operation.create!(
        user: user,
        operation_key: "own-private-document",
        state: "file_created",
        fingerprint: "a" * 64,
        target_path: "/PrivateDrafts/plan.docx",
        file_name: "plan.docx",
        file_type: "docx",
        draft_context: {
          draft_key: "new_topic_2",
          origin: origin,
        },
      )
      save_draft(user, "new_topic", "[Office link](#{share})")
      save_draft(user, "new_topic_2", "[Office document](#{marker})")
      save_draft(user, "new_topic_3", "[Wrong draft binding](#{marker})")
      save_draft(user, "new_topic_4", "In code only: `#{share}`")
      save_draft(other_user, "new_topic", "[Someone else's document](#{share})")

      get "/nextcloud-office/draft-document-links.json"

      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("drafts").pluck("draft_key")).to contain_exactly(
        "new_topic",
        "new_topic_2",
      )
      expect(response.body).not_to include(share, marker, "PrivateDrafts")
    end
  end
end
