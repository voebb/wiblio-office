import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";

export default class OfficeProfileFilesMenuItem extends Component {
  @service currentUser;
  @service siteSettings;

  <template>
    {{#if this.siteSettings.nextcloud_office_enabled}}
      <li class="office-profile-files-menu-item">
        <LinkTo @model={{this.currentUser}} @route="userActivity.officeFiles">
          {{dIcon "far-file-lines"}}
          <span class="item-label">
            {{i18n "nextcloud_office.personal_documents.navigation_label"}}
          </span>
        </LinkTo>
      </li>
    {{/if}}
  </template>
}
