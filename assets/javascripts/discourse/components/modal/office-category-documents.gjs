import Component from "@glimmer/component";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import OfficeDocumentsList from "../office-documents-list.gjs";

export default class OfficeCategoryDocuments extends Component {
  get endpoint() {
    return `/nextcloud-office/categories/${this.args.model.categoryId}/documents.json`;
  }

  <template>
    <DModal
      class="office-category-documents"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.category_documents.title"}}
    >
      <:body>
        <OfficeDocumentsList
          @emptyMessage="nextcloud_office.category_documents.empty"
          @endpoint={{this.endpoint}}
          @onFollowPost={{@closeModal}}
          @query={{hash include_subcategories=@model.includeSubcategories}}
          @showSharer={{true}}
        />
      </:body>
    </DModal>
  </template>
}
