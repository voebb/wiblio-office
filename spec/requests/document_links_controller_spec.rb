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
      expect(response.parsed_body.fetch("documents").pluck("title", "file_type")).to contain_exactly(
        ["Protokoll.docx", "docx"],
        ["Finanzen.XLSX", "xlsx"],
      )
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
