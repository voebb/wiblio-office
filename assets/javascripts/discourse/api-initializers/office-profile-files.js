import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import OfficeProfileFilesButton from "../components/office-profile-files-button.gjs";

export default apiInitializer((api) => {
  api.renderAfterWrapperOutlet(
    "user-activity-navigation-wrapper",
    OfficeProfileFilesButton
  );

  const user = api.getCurrentUser();
  const settings = api.container.lookup("service:site-settings");
  if (user && settings.nextcloud_office_enabled) {
    api.addQuickAccessProfileItem({
      className: "office-profile-files-menu-item",
      content: i18n("nextcloud_office.personal_documents.title"),
      href: `/u/${encodeURIComponent(user.username)}/activity/files`,
      icon: "far-file-lines",
    });
  }
});
