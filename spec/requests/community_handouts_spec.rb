# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::DocumentLinksController do
  fab!(:user)
  fab!(:other, :user)
  fab!(:members, :group)
  fab!(:readers, :group)
  fab!(:root, :category_with_definition)
  fab!(:child, :category)
  fab!(:topic) { Fabricate(:topic, category: child, user:) }
  fab!(:post) { Fabricate(:post, topic:, user:) }

  let(:base) { "/nextcloud-office/categories/#{root.id}" }
  let(:list) { "#{base}/documents.json?include_subcategories=true" }
  let(:counts) { "#{base}/document-counts.json" }

  before do
    skip "Optional Wiblio integration" unless defined?(::ZlbCommunity::CommunityHandout)
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.zlb_community_enabled = true
    root.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = members.id
    root.set_permissions(members.id => :full, readers.id => :full)
    root.save!
    ZlbCommunity::SyncCommunityGroup.on_category_changed(root)
    child.parent_category = root
    child.set_permissions(members.id => :full, readers.id => :full)
    child.save!
    members.add(user)
    readers.add(other)
    add_handout(post.reload, "Check.pdf")
  end

  def add_handout(source, name)
    path = "/zlb-community/c/#{root.id}/handouts/#{source.id}"
    ZlbCommunity::CommunityHandout.store!(root.reload, source, name, "synthetic body")
    source.update!(cooked: %(<p><a href="#{path}">#{name}</a></p>))
  end

  describe "#category_documents" do
    it "lists the member's visible attachments with their source, without exposing file content" do
      sign_in(user)
      get list
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents")).to contain_exactly(
        a_hash_including(
          "title" => "Check.pdf",
          "source" => "upload",
          "file_type" => "pdf",
          "open_path" => nil,
          "posts" => [a_hash_including("post_url" => post.relative_url)],
        ),
      )
      expect(response.body).not_to include(Base64.strict_encode64("synthetic body"))
      get "#{base}/documents.json"
      expect(response.parsed_body.fetch("documents")).to be_empty
    end

    it "groups a second visible post and drops its reference after the link is removed" do
      sign_in(user)
      second_topic = Fabricate(:topic, category: child, user:)
      other_post = Fabricate(:post, topic: second_topic, user:, cooked: post.cooked)
      TopicLink.extract_from(other_post)
      get list
      file = response.parsed_body.fetch("documents").sole
      expect(file["posts"].pluck("post_id")).to contain_exactly(post.id, other_post.id)
      get counts
      expect(response.parsed_body.fetch("counts")).to eq(child.id.to_s => 1)
      other_post.update!(cooked: "<p>Link removed</p>")
      get list
      expect(response.parsed_body["documents"].sole["posts"].pluck("post_id")).to eq([post.id])
    end

    it "counts a link in its own category and excludes it when the original becomes hidden" do
      sign_in(user)
      sibling = Fabricate(:private_category, parent_category: root, group: members)
      sibling_topic = Fabricate(:topic, category: sibling, user:)
      other_post = Fabricate(:post, topic: sibling_topic, user:, cooked: post.cooked)
      TopicLink.extract_from(other_post)
      endpoint = "/nextcloud-office/categories/#{sibling.id}/documents.json"
      get endpoint
      expect(response.parsed_body["documents"].sole["posts"].pluck("post_id")).to eq(
        [other_post.id],
      )
      get counts
      expect(response.parsed_body.fetch("counts")).to eq(child.id.to_s => 1, sibling.id.to_s => 1)
      post.update!(hidden: true)
      get endpoint
      expect(response.parsed_body["documents"]).to be_empty
      get counts
      expect(response.parsed_body["counts"]).to be_empty
    end

    it "ignores a re-share after the source no longer links to the attachment" do
      sign_in(user)
      other_post = Fabricate(:post, topic:, user:, cooked: post.cooked)
      TopicLink.extract_from(other_post)
      post.update!(cooked: "<p>Withdrawn</p>")
      get list
      expect(response.parsed_body.fetch("documents")).to be_empty
    end

    it "isolates handouts and re-shares when a child becomes its own community" do
      root_post = Fabricate(:post, topic: Fabricate(:topic, category: root, user:), user:)
      add_handout(root_post, "Parent.pdf")
      reference = Fabricate(:post, topic:, user:, cooked: root_post.cooked)
      TopicLink.extract_from(reference)
      readers.add(user)
      child.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = readers.id
      child.save!
      ZlbCommunity::SyncCommunityGroup.on_category_changed(child)
      child.reload
      local = Fabricate(:post, topic:, user:)
      local_path = "/zlb-community/c/#{child.id}/handouts/#{local.id}"
      ZlbCommunity::CommunityHandout.store!(child, local, "Child.pdf", "synthetic child")
      local.update!(cooked: %(<p><a href="#{local_path}">Child.pdf</a></p>))

      sign_in(user)
      get "/nextcloud-office/categories/#{child.id}/documents.json"
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents").pluck("title")).to eq(["Child.pdf"])
      get counts
      expect(response.parsed_body.fetch("counts")[child.id.to_s]).to eq(1)
    end

    it "batches protected originals from separate children even when only their re-shares are listed" do
      root_topic = Fabricate(:topic, category: root, user:)
      share = Fabricate(:post, topic: root_topic, user:, cooked: post.cooked)
      TopicLink.extract_from(share)
      count_queries =
        lambda do |expected|
          documents =
            DiscourseNextcloudOffice::DocumentLinks.new(
              base_url: SiteSetting.nextcloud_office_base_url,
              guardian: Guardian.new(User.find(user.id)),
            )
          result = nil
          queries =
            ActiveRecord::Base.uncached do
              track_sql_queries do
                result =
                  documents.category_documents(
                    category: root,
                    before: nil,
                    include_subcategories: false,
                  )
              end
            end
          expect(result[:documents].size).to eq(expected)
          queries.size
        end
      count_queries.call(1)
      one = count_queries.call(1)
      8.times do |index|
        sibling = Fabricate(:private_category, parent_category: root, group: members)
        source = Fabricate(:post, topic: Fabricate(:topic, category: sibling, user:), user:)
        add_handout(source, "File-#{index}.pdf")
        copy = Fabricate(:post, topic: root_topic, user:, cooked: source.cooked)
        TopicLink.extract_from(copy)
      end
      expect(count_queries.call(9)).to eq(one)
    end

    it "keeps pagination stable across two private attachments" do
      sign_in(user)
      add_handout(Fabricate(:post, topic:, user:), "Plan.docx")
      stub_const(DiscourseNextcloudOffice::DocumentLinks, :PAGE_SIZE, 1) do
        get list
        expect(response.parsed_body["documents"].pluck("title")).to eq(["Plan.docx"])
        cursor = response.parsed_body.fetch("next_before")
        get list, params: { before: cursor }
        expect(response.parsed_body["documents"].pluck("title")).to eq(["Check.pdf"])
        expect(response.parsed_body["next_before"]).to be_nil
      end
    end

    it "does not grant a category reader community membership" do
      sign_in(other)
      get list
      expect(response.status).to eq(200)
      expect(response.parsed_body.fetch("documents")).to be_empty
      get counts
      expect(response.parsed_body.fetch("counts")).to be_empty
    end

    it "omits attachments if the community plugin is disabled" do
      sign_in(user)
      SiteSetting.zlb_community_enabled = false
      get list
      expect(response.parsed_body.fetch("documents")).to be_empty
    end
  end

  describe "#category_counts" do
    it "requires a current source outside quotes and checks subcategory access" do
      sign_in(user)
      get counts
      expect(response.parsed_body.fetch("counts")).to eq(child.id.to_s => 1)
      original = post.cooked
      post.update!(cooked: "<blockquote>#{original}</blockquote>")
      get counts
      expect(response.parsed_body.fetch("counts")).to be_empty
      post.update!(cooked: original)
      child.set_permissions(readers.id => :full)
      child.save!
      get counts
      expect(response.parsed_body.fetch("counts")).to be_empty
    end
  end

  describe "#personal_documents" do
    it "hides an attachment after its source is hidden" do
      sign_in(user)
      get "/nextcloud-office/my-documents.json"
      expect(response.parsed_body["documents"].pluck("title")).to eq(["Check.pdf"])
      post.update!(hidden: true)
      get "/nextcloud-office/my-documents.json"
      expect(response.parsed_body.fetch("documents")).to be_empty
    end
  end
end
