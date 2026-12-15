import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";

export default class NextcloudOfficePendingUploads extends Component {
  @action
  select(entry) {
    this.args.closeModal();
    this.args.model.select(entry);
  }

  <template>
    <DModal
      class="nextcloud-office-pending-uploads-dialog"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.destination.pending_title"}}
    >
      <:body>
        <ul class="nextcloud-office-pending-list">
          {{#each @model.entries key="operationKey" as |entry|}}
            <li>
              <DButton
                @action={{fn this.select entry}}
                @translatedLabel={{entry.fileName}}
              />
            </li>
          {{/each}}
        </ul>
      </:body>
      <:footer>
        <DButton @action={{@closeModal}} @label="close" />
      </:footer>
    </DModal>
  </template>
}
