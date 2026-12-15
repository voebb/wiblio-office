import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import OfficeCategoryDocumentsModal from "../components/modal/office-category-documents.gjs";

export default class OfficeCategoryDocuments extends Service {
  @service currentUser;
  @service modal;
  @service site;
  @service siteSettings;

  get available() {
    return Boolean(
      this.currentUser &&
      this.siteSettings.nextcloud_office_enabled &&
      this.site.nextcloud_office_ready
    );
  }

  async counts(categoryId) {
    const { counts } = await ajax(
      `/nextcloud-office/categories/${categoryId}/document-counts.json`
    );
    return counts;
  }

  open(categoryId, { includeSubcategories = false, categoryName } = {}) {
    return this.modal.show(OfficeCategoryDocumentsModal, {
      model: { categoryId, includeSubcategories, categoryName },
    });
  }
}
