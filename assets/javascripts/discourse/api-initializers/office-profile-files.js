import { apiInitializer } from "discourse/lib/api";
import OfficeProfileFilesButton from "../components/office-profile-files-button.gjs";
import OfficeProfileFilesMenuItem from "../components/office-profile-files-menu-item.gjs";

export default apiInitializer((api) => {
  api.renderAfterWrapperOutlet(
    "user-activity-navigation-wrapper",
    OfficeProfileFilesButton
  );
  api.renderInOutlet(
    "user-menu-profile-before-drafts",
    OfficeProfileFilesMenuItem
  );
});
