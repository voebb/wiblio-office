import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";

export default class OfficeCategoryDocumentsButton extends Component {
  @service officeCategoryDocuments;
  @service router;

  get showButton() {
    return (
      this.officeCategoryDocuments.available &&
      this.args.outletArgs.category?.id
    );
  }

  @action
  open() {
    return this.officeCategoryDocuments.open(this.args.outletArgs.category.id, {
      includeSubcategories:
        !this.router.currentRoute?.attributes?.noSubcategories,
    });
  }

  <template>
    {{#if this.showButton}}
      <DButton
        aria-haspopup="dialog"
        class="btn-default office-category-documents-button"
        @action={{this.open}}
        @icon="far-file-lines"
        @title="nextcloud_office.category_documents.title"
      />
    {{/if}}
  </template>
}
