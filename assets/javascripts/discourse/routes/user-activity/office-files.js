import { service } from "@ember/service";
import DiscourseRoute from "discourse/routes/discourse";
import { i18n } from "discourse-i18n";

export default class UserActivityOfficeFiles extends DiscourseRoute {
  @service currentUser;
  @service router;
  @service siteSettings;

  beforeModel() {
    const user = this.modelFor("user");
    if (
      !this.siteSettings.nextcloud_office_enabled ||
      !this.currentUser ||
      this.currentUser.id !== user?.id
    ) {
      return this.router.replaceWith("userActivity.topics");
    }
  }

  titleToken() {
    return i18n("nextcloud_office.personal_documents.title");
  }
}
