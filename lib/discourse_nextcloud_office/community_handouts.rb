# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # Only the original post owns the stored file. A new link contributes a
  # source in its own scope, but it never grants access to the original.
  class CommunityHandouts
    def initialize(guardian, visible_posts)
      @guardian = guardian
      @visible_posts = visible_posts
      @paths = {}
      @roots = {}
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

    def each_reference(post)
      return if @paths.empty? || !post.cooked.to_s.include?("/handouts/")

      category = post.topic.category
      root_id = category.category_community_group ? category.id : category.parent_category_id
      links(post)
        .sort_by(&:last)
        .reverse_each do |root, source_id|
          next if root != root_id
          key = [root, source_id]
          @files[key] = authorized_file(root, source_id) unless @files.key?(key)
          yield @files[key], source_id if @files[key]
        end
    end

    private

    def links(post)
      fragment = Nokogiri::HTML5.fragment(post.cooked.to_s)
      fragment.css("aside.quote, blockquote, .elided, pre, code").remove
      fragment.css("a[href]").filter_map { |anchor| @paths[anchor["href"]] }.uniq
    end

    def authorized_file(root_id, source_id)
      source = @visible_posts.includes(topic: :category).find_by(id: source_id)
      unless source && @guardian.can_see?(source) && links(source).include?([root_id, source_id])
        return
      end

      root = @roots[root_id] ||= Category.includes(:community_group).find_by(id: root_id)
      return unless root
      handouts = ::ZlbCommunity::CommunityHandout
      filename =
        if handouts.respond_to?(:filename)
          handouts.filename(root, source, @guardian)
        else
          handouts.read(root, source, @guardian).first
        end
      { reference_id: "handout-#{source_id}", handout: filename }
    rescue Discourse::NotFound
      nil
    end
  end
end
