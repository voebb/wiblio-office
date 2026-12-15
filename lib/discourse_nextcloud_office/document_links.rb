# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class DocumentLinks
    PAGE_SIZE = 25
    ATTACHMENT_FORMATS = %w[docx xlsx pptx pdf].freeze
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

    def category_counts(category:)
      children = Category.secured(@guardian).where(parent_category_id: category.id)
      posts = publication_posts(category: children)
      references = Hash.new { |hash, category_id| hash[category_id] = Set.new }
      each_file_reference(posts, nextcloud_links(posts), forum_uploads(posts)) do |entry, post, _|
        references[post.topic.category_id].add(entry.fetch(:reference_id))
      end
      references.transform_values(&:size)
    end

    def category_documents(category:, before:, include_subcategories:)
      posts = publication_posts(category:, include_subcategories:)
      grouped_documents(posts, before:)
    end

    def personal_documents(before:)
      grouped_documents(publication_posts(author: @guardian.user), before:)
    end

    def current_share_url(link_id)
      link = publication_links.find_by(id: link_id)
      link.url if link && published_reference(link, {})
    end

    def drafts(offset:)
      candidates = Draft.stream(user: @guardian.user, offset: offset, limit: PAGE_SIZE + 1).to_a

      {
        drafts: candidates.first(PAGE_SIZE).filter_map { |draft| draft_reference(draft) },
        next_offset: candidates.length > PAGE_SIZE ? offset + PAGE_SIZE : nil,
      }
    end

    private

    def grouped_documents(posts, before:)
      links = nextcloud_links(posts)
      uploads = forum_uploads(posts)
      if before.is_a?(Integer)
        before = links.find_by(id: before)&.then { |link| [link.post_id, 1, link.id] }
      end

      groups = {}
      seen = Set.new
      badges = {}
      next_before = nil
      last_position = nil

      each_file_reference(posts, links, uploads) do |entry, post, position|
        reference_id = entry.fetch(:reference_id)
        if (group = groups[reference_id])
          group[post.id] ||= with_category_details(entry, post, badges)
        elsif seen.add?(reference_id) && (!before || (position <=> before).negative?)
          if groups.size < PAGE_SIZE
            groups[reference_id] = { post.id => with_category_details(entry, post, badges) }
            last_position = position
          else
            next_before ||= last_position.join("-")
          end
        end
      end

      {
        documents:
          groups.map { |reference_id, group| grouped_document(reference_id, group.values) },
        next_before: next_before,
      }
    end

    def each_file_reference(posts, links, uploads)
      handouts = CommunityHandouts.new(@guardian, publication_posts)
      referenced_posts =
        posts.where(id: links.select(:post_id)).or(posts.where(id: uploads.select(:target_id)))
      referenced_posts = referenced_posts.or(handouts.candidates(posts))
      referenced_posts
        .includes(:user, topic: handouts.category_preload)
        .find_in_batches(batch_size: 100, order: :desc) do |batch|
          post_ids = batch.map(&:id)
          links_by_post = links.where(post_id: post_ids).order(id: :desc).group_by(&:post_id)
          uploads_by_post =
            uploads
              .where(target_id: post_ids)
              .includes(upload: { access_control_post: :topic })
              .order(id: :desc)
              .group_by(&:target_id)

          visible = batch.select { |post| @guardian.can_see?(post) }
          handouts.preload(visible)
          visible.each do |post|
            handouts.each_reference(post) do |handout, source_id|
              yield handout, post, [post.id, 2, source_id]
            end

            rendered_by_post = {}
            links_by_post
              .fetch(post.id, [])
              .each do |link|
                share = share_reference(link, post, rendered_by_post)
                yield share, post, [post.id, 1, link.id] if share
              end

            references = uploads_by_post.fetch(post.id, [])
            next if references.empty?

            urls, hashes = current_attachment_links(post)
            references.each do |reference|
              upload = reference.upload
              next if hashes.exclude?(upload.sha1) && urls.exclude?(upload.url)
              next unless @guardian.can_see_upload?(upload)

              file = { reference_id: "upload-#{upload.id}", upload: }
              yield file, post, [post.id, 0, reference.id]
            end
          end
        end
    end

    def current_attachment_links(post)
      fragment = Nokogiri::HTML5.fragment(post.cooked.to_s)
      fragment.css("aside.quote, blockquote, .elided, pre, code").remove
      urls = Set.new
      hashes = Set.new
      post.each_upload_url(fragments: fragment) do |url, _, sha1|
        urls.add(url)
        hashes.add(sha1) if sha1.present?
      end
      [urls, hashes]
    end

    def forum_uploads(posts)
      UploadReference
        .joins(:upload)
        .where(target_type: "Post", target_id: posts.select(:id))
        .where("LOWER(uploads.extension) IN (?)", ATTACHMENT_FORMATS)
    end

    def publication_links(**filters)
      nextcloud_links(publication_posts(**filters)).includes(post: [:user, { topic: :category }])
    end

    def nextcloud_links(posts)
      TopicLink.where(post_id: posts.select(:id), quote: false, reflection: false).where(
        "LOWER(domain) = ?",
        @host,
      )
    end

    def publication_posts(author: nil, category: nil, include_subcategories: false)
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
        topics = topics.where(category: category)
      end

      posts =
        Post.where(topic_id: topics.select(:id), post_type: Post.types[:regular], hidden: false)
      posts = posts.where(user_id: author.id) if author

      posts
    end

    def grouped_document(reference_id, posts)
      newest = posts.first
      {
        reference_id: reference_id,
        title:
          newest[:title] || posts.find { |post| post[:link_label] }&.fetch(:link_label) ||
            posts.find { |post| post[:preview_name] }&.fetch(:preview_name) ||
            I18n.t("nextcloud_office.category_documents.filename_unavailable"),
        source: newest.fetch(:source),
        file_type: newest[:file_type] || document_file_type(posts),
        open_path: newest[:open_path],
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

    # Counts and cursors only need the identity. Build labels, previews and
    # author information for posts in the requested page.
    def with_category_details(file, post, badges)
      category = post.topic.category
      badges[category.id] ||= CategoryBadgeSerializer.new(
        category,
        scope: @guardian,
        root: false,
      ).as_json
      details =
        if (name = file[:handout])
          { source: :upload, title: name, file_type: File.extname(name).delete_prefix(".") }
        elsif (upload = file[:upload])
          { source: :upload, title: upload.original_filename, file_type: upload.extension.downcase }
        else
          link = file.fetch(:link)
          {
            source: :nextcloud,
            link_label: link_label(file.fetch(:matches)),
            preview_name: preview_file_name(file.fetch(:matches), link.url),
            open_path: "#{Discourse.base_path}/nextcloud-office/shared-files/#{link.id}/open",
          }
        end
      post_reference(post).merge(details, category: badges.fetch(category.id))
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
      post = link.post
      return unless post && @guardian.can_see?(post)

      share = share_reference(link, post, rendered_by_post)
      return unless share

      post_reference(post).merge(
        reference_id: share.fetch(:reference_id),
        link_label: link_label(share.fetch(:matches)),
      )
    end

    def share_reference(link, post, rendered_by_post)
      token = OfficeUrl.token_for(link.url, base_url: @base_url)
      return unless token

      rendered =
        rendered_by_post[post.id] ||= OfficeUrl.rendered_links(post.cooked, exclude_quotes: true)
      matches = rendered[link.url]
      return if matches.blank?

      { reference_id: OfficeUrl.digest([@base_url, token].join("/")), link:, matches: }
    end

    def post_reference(post)
      {
        post_id: post.id,
        post_number: post.post_number,
        post_url: post.relative_url,
        topic_title: post.topic.title,
        category_id: post.topic.category_id,
        author: document_author(post.user),
        created_at: post.created_at,
        activity_at: post.last_version_at || post.created_at,
      }
    end

    def document_author(user)
      return if !user

      author = { username: user.username, avatar_template: user.avatar_template }
      if user.is_system_user? && SiteSetting.use_site_small_logo_as_system_avatar &&
           SiteSetting.logo_small && SiteSetting.logo_small_dark
        author[:dark_avatar_template] = Discourse.store.cdn_url(SiteSetting.logo_small_dark.url)
      end
      author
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
