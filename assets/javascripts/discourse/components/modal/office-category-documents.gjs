import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { ajax } from "discourse/lib/ajax";
import { shortDate } from "discourse/lib/formatter";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import dAvatar from "discourse/ui-kit/helpers/d-avatar";
import dCategoryBadge from "discourse/ui-kit/helpers/d-category-badge";
import dFormatDate from "discourse/ui-kit/helpers/d-format-date";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import dLoadingSpinner from "discourse/ui-kit/helpers/d-loading-spinner";
import { i18n } from "discourse-i18n";

function isReply(source) {
  return source.post_number > 1;
}

export default class OfficeCategoryDocuments extends Component {
  @tracked documents = [];
  @tracked loading = false;
  @tracked failed = false;
  @tracked nextBefore;

  @action
  async loadMore() {
    if (this.loading) {
      return;
    }

    this.loading = true;
    this.failed = false;

    try {
      const { documents, next_before } = await ajax(
        `/nextcloud-office/categories/${this.args.model.categoryId}/documents.json`,
        {
          data: {
            include_subcategories: this.args.model.includeSubcategories,
            ...(this.nextBefore ? { before: this.nextBefore } : {}),
          },
        }
      );
      this.documents = [...this.documents, ...documents];
      this.nextBefore = next_before;
    } catch {
      this.failed = true;
    } finally {
      this.loading = false;
    }
  }

  @action
  followPost(event) {
    if (
      event.button === 0 &&
      !event.altKey &&
      !event.ctrlKey &&
      !event.metaKey &&
      !event.shiftKey
    ) {
      this.args.closeModal();
    }
  }

  <template>
    <DModal
      class="office-category-documents"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.category_documents.title"}}
      {{didInsert this.loadMore}}
    >
      <:body>
        {{#if this.documents.length}}
          <table class="d-table">
            <thead class="d-table__header">
              <tr>
                <th class="d-table__header-cell" scope="col">
                  {{i18n "nextcloud_office.category_documents.name"}}
                </th>
                <th class="d-table__header-cell" scope="col">
                  {{i18n "nextcloud_office.category_documents.author"}}
                </th>
                <th class="d-table__header-cell" scope="col">
                  {{i18n "nextcloud_office.category_documents.created"}}
                </th>
                <th class="d-table__header-cell" scope="col">
                  {{i18n "nextcloud_office.category_documents.activity"}}
                </th>
              </tr>
            </thead>
            {{#each this.documents key="reference_id" as |document|}}
              <tbody class="office-category-documents__document">
                <tr class="d-table__row">
                  <td class="d-table__cell --overview">
                    <span class="d-table__value-wrapper">
                      {{dIcon "far-file-lines"}}
                      <span class="office-category-documents__name">
                        {{document.title}}
                      </span>
                    </span>
                  </td>
                  <td class="d-table__cell --detail">
                    <span class="d-table__mobile-label">
                      {{i18n "nextcloud_office.category_documents.author"}}
                    </span>
                    <span class="office-category-documents__avatars">
                      {{#each document.authors key="username" as |author|}}
                        {{dAvatar author imageSize="tiny" alt=true}}
                      {{/each}}
                    </span>
                  </td>
                  <td class="d-table__cell --detail">
                    <span class="d-table__mobile-label">
                      {{i18n "nextcloud_office.category_documents.created"}}
                    </span>
                    <time datetime={{document.created_at}}>
                      {{shortDate document.created_at}}
                    </time>
                  </td>
                  <td class="d-table__cell --detail">
                    <span class="d-table__mobile-label">
                      {{i18n "nextcloud_office.category_documents.activity"}}
                    </span>
                    {{dFormatDate document.activity_at format="tiny"}}
                  </td>
                </tr>
                <tr class="d-table__row">
                  <td
                    class="d-table__cell office-category-documents__source-cell"
                    colspan="4"
                  >
                    <ul class="office-category-documents__sources">
                      {{#each document.posts key="post_id" as |source|}}
                        <li>
                          <a
                            href={{source.post_url}}
                            {{on "click" this.followPost}}
                          >
                            {{#if (isReply source)}}
                              {{i18n
                                "nextcloud_office.category_documents.reply"
                                topic=source.topic_title
                                number=source.post_number
                              }}
                            {{else}}
                              {{source.topic_title}}
                            {{/if}}
                          </a>
                          {{dCategoryBadge
                            source.category
                            hideParent=true
                            previewColor=true
                          }}
                        </li>
                      {{/each}}
                    </ul>
                  </td>
                </tr>
              </tbody>
            {{/each}}
          </table>
        {{/if}}

        {{#if this.loading}}
          <div role="status">
            {{dLoadingSpinner}}
            <span class="sr-only">{{i18n "loading"}}</span>
          </div>
        {{else if this.failed}}
          <p role="alert">{{i18n
              "nextcloud_office.category_documents.failed"
            }}</p>
          <DButton
            @action={{this.loadMore}}
            @label="nextcloud_office.category_documents.retry"
          />
        {{else if this.nextBefore}}
          <DButton
            @action={{this.loadMore}}
            @label="nextcloud_office.category_documents.more"
          />
        {{else}}
          {{#unless this.documents.length}}
            <p>{{i18n "nextcloud_office.category_documents.empty"}}</p>
          {{/unless}}
        {{/if}}
      </:body>
    </DModal>
  </template>
}
