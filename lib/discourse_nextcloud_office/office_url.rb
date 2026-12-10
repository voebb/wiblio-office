# frozen_string_literal: true

require "digest"
require "securerandom"
require "uri"

module ::DiscourseNextcloudOffice
  # Recognizes Nextcloud Office share links on the configured origin; it does
  # not prove who created the share or that it grants download access.
  module OfficeUrl
    TOKEN_PATTERN = /\A[A-Za-z0-9-]{1,32}\z/
    DIRECT_PATH = "/index.php/apps/richdocuments/public"
    SHARE_PATH = %r{\A(?:/s|/index\.php/s)/[^/]+\z}

    module_function

    def extract(raw, base_url:)
      entries = candidates(raw, base_url)
      return [] if entries.empty?

      # Each occurrence needs its own URL while cooking so a code example and
      # a clickable link to the same file can be distinguished.
      marker_prefix = "https://example.com/discourse-office-reference-#{SecureRandom.hex(16)}-"
      marked = raw.dup
      entries.each_with_index.reverse_each do |entry, index|
        marked[entry[:offset], entry[:url].length] = "#{marker_prefix}#{index}"
      end
      links = rendered_links(PrettyText.markdown(marked))

      entries
        .each_with_index
        .filter_map do |entry, index|
          marker = "#{marker_prefix}#{index}"
          if linked_reference?(links[marker], entry, marker)
            entry.merge(digest: digest(entry[:url]))
          end
        end
        .uniq { |entry| entry[:url] }
    end

    def linked?(raw, cooked:, base_url:)
      entries = candidates(raw, base_url)
      return false if entries.empty?

      links = rendered_links(cooked)
      entries.any? { |entry| linked_reference?(links[entry[:url]], entry, entry[:url]) }
    end

    def candidates(raw, base_url)
      origin = parse_origin(base_url)
      return [] if origin.nil? || raw.blank?

      entries = []
      raw.scan(%r{https://[^\s<>()\[\]`]+}) do |candidate|
        offset = Regexp.last_match.begin(0)
        url = candidate.sub(/[.,;:]+\z/, "")
        parsed = parse_url(url, origin)
        entries << parsed.merge(offset: offset, **reference_span(raw, offset, url)) if parsed
      end
      entries
    end

    def reference_span(raw, offset, url)
      start = offset
      finish = offset + url.length
      if start.positive? && raw[start - 1] == "<" && raw[finish] == ">"
        start -= 1
        finish += 1
      end

      if raw[finish] == ")" && raw[0...start].end_with?("](")
        bracket = raw.rindex("[", start)
        if bracket && raw[bracket...start].match?(/\A\[[^\]\n]*\]\(\z/)
          return { start: bracket, finish: finish + 1, labeled: true }
        end
      end
      { start: start, finish: finish, labeled: false }
    end

    def rendered_links(cooked, exclude_quotes: false)
      document = Nokogiri::HTML5.fragment(cooked.to_s)
      document.css("pre, code").remove
      document.css("aside.quote, .elided").remove if exclude_quotes
      document
        .css("a[href], aside.onebox[data-onebox-src]")
        .group_by { |link| link["href"] || link["data-onebox-src"] }
    end

    def linked_reference?(links, entry, url)
      return false unless links

      links.any? do |link|
        entry[:labeled] || link.text == url || link.matches?(".onebox, .inline-onebox")
      end
    end

    def token_for(url, base_url:)
      parsed = parse_url(url.to_s, parse_origin(base_url))
      parsed && parsed[:token]
    end

    def digest(url)
      Digest::SHA256.hexdigest(url.to_s)
    end

    def parse_origin(base_url)
      uri = URI.parse(base_url.to_s)
      return nil unless uri.is_a?(URI::HTTPS) && uri.host.present?
      return nil if uri.path.present? && uri.path != "/"

      uri
    rescue URI::InvalidURIError
      nil
    end

    def parse_url(url, origin)
      return nil if origin.nil?

      uri = URI.parse(url)
      return nil unless uri.is_a?(URI::HTTPS)
      return nil unless uri.hostname&.casecmp?(origin.hostname) && uri.port == origin.port
      return nil if uri.userinfo || uri.fragment

      token = token_from(uri)
      return nil unless token&.match?(TOKEN_PATTERN)

      { url: url, token: token, form: uri.path == DIRECT_PATH ? :direct : :share }
    rescue URI::InvalidURIError
      nil
    end

    def token_from(uri)
      if uri.path == DIRECT_PATH
        parameters = URI.decode_www_form(uri.query.to_s)
        return nil unless parameters.map(&:first).uniq == ["shareToken"]

        parameters.to_h["shareToken"]
      elsif uri.path.match?(SHARE_PATH) && uri.query.nil?
        uri.path.split("/").last
      end
    end
  end
end
