import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import OfficeCategoryDocuments from "../../components/modal/office-category-documents.gjs";

export default class OfficeCategoryDocumentsButton extends Component {
  @service currentUser;
  @service modal;
  @service router;
  @service siteSettings;

  get showButton() {
    return (
      this.siteSettings.nextcloud_office_enabled &&
      this.currentUser &&
      this.args.outletArgs.category?.id
    );
  }

  @action
  open() {
    return this.modal.show(OfficeCategoryDocuments, {
      model: {
        categoryId: this.args.outletArgs.category.id,
        includeSubcategories:
          !this.router.currentRoute?.attributes?.noSubcategories,
      },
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
