# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class DocumentLinksController < ApplicationController
    before_action { RateLimits.check_status!(current_user) }

    def mine
      render json: document_links.published(before: page_position(:before), author: current_user)
    end

    def personal_documents
      render json: document_links.personal_documents(before: document_cursor)
    end

    def category
      render json:
               document_links.published(before: page_position(:before), category: visible_category)
    end

    def category_counts
      render json: { counts: document_links.category_counts(category: visible_category) }
    end

    def category_documents
      render json:
               document_links.category_documents(
                 category: visible_category,
                 before: document_cursor,
                 include_subcategories: params[:include_subcategories] == "true",
               )
    end

    def open_shared_file
      url = document_links.current_share_url(params[:link_id])
      raise Discourse::NotFound if !url

      response.headers["Referrer-Policy"] = "no-referrer"
      head :found, location: url
    end

    def drafts
      render json: document_links.drafts(offset: page_position(:offset) || 0)
    end

    private

    def visible_category
      category = Category.find_by(id: params[:category_id])
      raise Discourse::NotFound unless guardian.can_see?(category)

      category
    end

    def document_links
      DocumentLinks.new(base_url: configuration.base_url, guardian: guardian)
    end

    def document_cursor
      value = params[:before]
      if value.is_a?(String) && value.match?(/\A[0-9]{1,18}-[012]-[0-9]{1,18}\z/)
        return value.split("-").map(&:to_i)
      end

      page_position(:before)
    end

    def page_position(key)
      return if !params.key?(key)

      value = params[key]
      unless value.is_a?(String) && value.match?(/\A[0-9]{1,18}\z/)
        raise Discourse::InvalidParameters.new(key)
      end

      value.to_i
    end
  end
end
