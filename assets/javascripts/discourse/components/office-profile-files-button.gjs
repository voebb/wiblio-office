import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class OfficeProfileFilesButton extends Component {
  @service currentUser;
  @service router;
  @service siteSettings;

  get showButton() {
    const route = this.router.currentRoute;
    if (
      !this.siteSettings.nextcloud_office_enabled ||
      !this.currentUser ||
      route?.name !== "userActivity.topics"
    ) {
      return false;
    }

    const profile = route.find((info) => info.name === "user")?.attributes;
    return profile?.id === this.currentUser.id;
  }

  <template>
    {{#if this.showButton}}
      <LinkTo
        class="btn btn-default office-profile-files-button"
        @model={{this.currentUser}}
        @route="userActivity.officeFiles"
      >
        {{dIcon "far-file-lines"}}
        <span>{{i18n "nextcloud_office.personal_documents.navigation_label"}}</span>
      </LinkTo>
    {{/if}}
  </template>
}
