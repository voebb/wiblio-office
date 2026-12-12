# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class DocumentLinks
    PAGE_SIZE = 25
    UUID_PREFIX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}-/i
    PRIVATE_REFERENCE = %r{\A/nextcloud-office/draft-ref/([a-zA-Z0-9_-]{1,128})\z}

    def initialize(base_url:, guardian:)
      @base_url = base_url
      @host = URI.parse(base_url).host
      @guardian = guardian
    end

    def published(before:, author: nil, category: nil)
      links = publication_links(author: author, category: category)
      links = links.where("topic_links.id < ?", before) if before
      candidates = links.order(id: :desc).limit(PAGE_SIZE + 1).to_a
      results = candidates.first(PAGE_SIZE)
      rendered_by_post = {}

      {
        documents: results.filter_map { |link| published_reference(link, rendered_by_post) },
        next_before: candidates.length > PAGE_SIZE ? results.last.id : nil,
      }
    end

    def category_documents(category:, before:, include_subcategories:)
      links = publication_links(category:, include_subcategories:)
      grouped_documents(links, before:)
    end

    def personal_documents(before:)
      grouped_documents(publication_links(author: @guardian.user), before:)
    end

    def drafts(offset:)
      candidates = Draft.stream(user: @guardian.user, offset: offset, limit: PAGE_SIZE + 1).to_a

      {
        drafts: candidates.first(PAGE_SIZE).filter_map { |draft| draft_reference(draft) },
        next_offset: candidates.length > PAGE_SIZE ? offset + PAGE_SIZE : nil,
      }
    end

    private

    def grouped_documents(links, before:)
      groups = {}
      seen = Set.new
      badges = {}
      next_before = nil

      links.find_in_batches(batch_size: 100, order: :desc) do |batch|
        rendered_by_post = {}
        batch.each do |link|
          entry = published_reference(link, rendered_by_post)
          next unless entry

          reference_id = entry.fetch(:reference_id)
          if (group = groups[reference_id])
            group.fetch(:posts)[entry.fetch(:post_id)] ||= with_category_details(
              entry,
              link,
              rendered_by_post,
              badges,
            )
          elsif seen.add?(reference_id) && (!before || link.id < before)
            if groups.size < PAGE_SIZE
              groups[reference_id] = {
                newest_link_id: link.id,
                posts: {
                  entry.fetch(:post_id) =>
                    with_category_details(entry, link, rendered_by_post, badges),
                },
              }
            else
              next_before ||= groups.values.last.fetch(:newest_link_id)
            end
          end
        end
      end

      {
        documents:
          groups.map do |reference_id, group|
            grouped_document(reference_id, group.fetch(:posts).values)
          end,
        next_before: next_before,
      }
    end

    def publication_links(author: nil, category: nil, include_subcategories: false)
      topics = Topic.listable_topics.visible.secured(@guardian).where.missing(:shared_draft)
      if include_subcategories
        topics = topics.where(category_id: Category.subcategory_ids(category.id))
        unless SiteSetting.show_category_definitions_in_topic_lists
          topics =
            topics.joins(:category).where(
              "categories.topic_id IS DISTINCT FROM topics.id OR topics.category_id = ?",
              category.id,
            )
        end
      elsif category
        topics = topics.where(category_id: category.id)
      end

      posts =
        Post.where(topic_id: topics.select(:id), post_type: Post.types[:regular], hidden: false)
      posts = posts.where(user_id: author.id) if author

      TopicLink
        .where(post_id: posts.select(:id), quote: false, reflection: false)
        .where("LOWER(domain) = ?", @host)
        .includes(post: [:user, { topic: :category }])
    end

    def grouped_document(reference_id, posts)
      {
        reference_id: reference_id,
        title:
          posts.find { |post| post[:link_label] }&.fetch(:link_label) ||
            posts.find { |post| post[:preview_name] }&.fetch(:preview_name) ||
            I18n.t("nextcloud_office.category_documents.filename_unavailable"),
        file_type: document_file_type(posts),
        authors:
          posts.filter_map { |post| post[:author] }.uniq { |author| author.fetch(:username) },
        created_at: posts.pluck(:created_at).min,
        activity_at: posts.pluck(:activity_at).max,
        posts:
          posts
            .sort_by { |post| [post.fetch(:created_at), post.fetch(:post_id)] }
            .map { |post| post.slice(:post_id, :post_number, :post_url, :topic_title, :category) },
      }
    end

    def document_file_type(posts)
      %i[preview_name link_label].each do |attribute|
        posts.each do |post|
          extension = post[attribute].to_s[/\.([a-z0-9]+)\z/i, 1]
          format = OfficeFormat.normalize(extension)
          return format if format
        end
      end
      nil
    end

    def with_category_details(entry, link, rendered_by_post, badges)
      category = link.post.topic.category
      badges[category.id] ||= CategoryBadgeSerializer.new(
        category,
        scope: @guardian,
        root: false,
      ).as_json
      links = rendered_by_post.fetch(link.post_id).fetch(link.url)
      entry.merge(
        category: badges.fetch(category.id),
        preview_name: preview_file_name(links, link.url),
      )
    end

    def preview_file_name(links, url)
      links.each do |link|
        next unless link.matches?("aside.onebox.allowlistedgeneric")

        heading = link.css(".onebox-body h3 a").find { |anchor| anchor["href"] == url }
        next unless heading

        name = heading.text.squish.sub(UUID_PREFIX, "")
        next if name.match?(%r{[/\\]}) || name.match?(FileName::CONTROL_AND_DIRECTIONAL)
        return name if OfficeFormat.supported?(File.extname(name).delete_prefix("."))
      end
      nil
    end

    def published_reference(link, rendered_by_post)
      token = OfficeUrl.token_for(link.url, base_url: @base_url)
      post = link.post
      return unless token && post && @guardian.can_see?(post)

      rendered =
        rendered_by_post[post.id] ||= OfficeUrl.rendered_links(post.cooked, exclude_quotes: true)
      matching_links = rendered[link.url]
      return if matching_links.blank?

      {
        reference_id: OfficeUrl.digest([@base_url, token].join("/")),
        post_id: post.id,
        post_number: post.post_number,
        post_url: post.relative_url,
        topic_title: post.topic.title,
        category_id: post.topic.category_id,
        link_label: link_label(matching_links),
        author:
          post.user && { username: post.user.username, avatar_template: post.user.avatar_template },
        created_at: post.created_at,
        activity_at: post.last_version_at || post.created_at,
      }
    end

    def link_label(links)
      links.each do |link|
        next unless link.name == "a" && link.ancestors("aside.onebox").empty?

        label = link.text.squish
        return label if label.present? && !label.match?(%r{https?://}i)
      end
      nil
    end

    def draft_reference(draft)
      return if draft.draft_key.start_with?(Draft::NEW_PRIVATE_MESSAGE)

      data = draft.parsed_data
      reply = data["reply"]
      return unless reply.is_a?(String)
      if OfficeUrl.candidates(reply, @base_url).empty? && !DraftLifecycle::MARKER.match?(reply)
        return
      end

      topic = draft.topic || draft.post&.topic
      return if draft.topic_id && !topic
      return if topic && (topic.private_message? || !@guardian.can_see?(topic))
      return if draft.post_id.present? && !@guardian.can_see?(draft.post)

      links = OfficeUrl.rendered_links(PrettyText.markdown(reply), exclude_quotes: true).keys
      return unless office_link?(links) || private_office_draft?(draft, links)

      {
        draft_key: draft.draft_key,
        title: data["title"].presence || topic&.title,
        updated_at: draft.updated_at,
      }
    end

    def office_link?(links)
      links.any? { |url| OfficeUrl.token_for(url, base_url: @base_url) }
    end

    def private_office_draft?(draft, links)
      keys =
        links.filter_map do |url|
          path = url.delete_prefix(Discourse.base_url).delete_prefix(Discourse.base_path)
          PRIVATE_REFERENCE.match(path)&.[](1)
        end
      return false if keys.empty?

      Operation
        .where(
          user_id: draft.user_id,
          operation_key: keys,
          state: %w[file_created publishing completed],
        )
        .where("draft_context ->> 'draft_key' = ?", draft.draft_key)
        .where("draft_context ->> 'origin' = ?", @base_url)
        .exists?
    end
  end
end
