# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # Only the original post owns the stored file. A new link contributes a
  # source in its own scope, but it never grants access to the original.
  class CommunityHandouts
    def initialize(guardian, visible_posts)
      @guardian = guardian
      @visible_posts = visible_posts
      @paths = {}
      @references = {}
      @files = {}
      return unless defined?(::ZlbCommunity::CommunityHandout) && SiteSetting.zlb_community_enabled

      PluginStoreRow
        .where(plugin_name: ::ZlbCommunity::CommunityHandout::STORE)
        .pluck(:key)
        .each do |key|
          next unless key.match?(/\A\d+:\d+\z/)
          root_id, source_id = key.split(":").map(&:to_i)
          path = "/zlb-community/c/#{root_id}/handouts/#{source_id}"
          @paths[path] = @paths[Discourse.base_url_no_prefix + path] = [root_id, source_id]
        end
    end

    # Keep Office independent of Wiblio when no protected sources exist.
    # Loading the links per batch avoids a lookup per re-shared document.
    def category_preload
      @paths.empty? ? :category : { category: :category_community_group }
    end

    def candidates(posts)
      return posts.none if @paths.empty?
      linked = TopicLink.where(url: @paths.keys, quote: false, reflection: false)
      posts.where(id: @paths.values.map(&:last).uniq).or(posts.where(id: linked.select(:post_id)))
    end

    def preload(posts)
      return if @paths.empty?
      @references = posts.to_h { |post| [post.id, references_for(post)] }
      pending = @references.values.flatten(1).uniq.reject { |key| @files.key?(key) }
      return if pending.empty?

      roots = Category.includes(:community_group).where(id: pending.map(&:first)).index_by(&:id)
      sources = posts.index_by(&:id)
      # A re-share may point outside the current category, author or batch.
      missing = pending.map(&:last).uniq - sources.keys
      if missing.present?
        @visible_posts
          .includes(topic: category_preload)
          .where(id: missing)
          .each do |source|
            next unless @guardian.can_see?(source)
            sources[source.id] = source
            @references[source.id] = references_for(source)
          end
      end

      originals =
        pending.filter_map do |key|
          @files[key] = nil
          root_id, source_id = key
          next unless roots[root_id] && @references[source_id]&.include?(key)
          [roots.fetch(root_id), sources.fetch(source_id)]
        end
      @files.merge!(filenames(originals))
    end

    def each_reference(post)
      @references
        .fetch(post.id, [])
        .sort_by(&:last)
        .reverse_each do |key|
          name = @files[key]
          next if name.blank?
          source_id = key.last
          yield({ reference_id: "handout-#{source_id}", handout: name }, source_id)
        end
    end

    private

    def references_for(post)
      return [] if post.cooked.to_s.exclude?("/handouts/")
      category = post.topic.category
      return [] unless category
      root_id = category.category_community_group ? category.id : category.parent_category_id
      fragment = Nokogiri::HTML5.fragment(post.cooked.to_s)
      fragment.css("aside.quote, blockquote, .elided, pre, code").remove
      fragment
        .css("a[href]")
        .filter_map do |anchor|
          key = @paths[anchor["href"]]
          key if key && key.first == root_id
        end
        .uniq
    end

    def filenames(originals)
      handouts = ::ZlbCommunity::CommunityHandout
      return handouts.filenames(originals, @guardian) if handouts.respond_to?(:filenames)

      # Compatibility with Wiblio versions that only support individual reads.
      originals
        .filter_map do |root, source|
          [[root.id, source.id], handouts.read(root, source, @guardian).first]
        rescue Discourse::NotFound
          nil
        end
        .to_h
    end
  end
end
