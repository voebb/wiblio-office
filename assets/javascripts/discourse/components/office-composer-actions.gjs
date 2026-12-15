import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { or } from "discourse/truth-helpers";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { officeDrafts } from "../lib/office-draft-reference.js";
import OfficeDrafts from "./modal/nextcloud-office-drafts.gjs";

export default class OfficeComposerActions extends Component {
  @service composer;
  @service modal;
  @service nextcloudOffice;
  @service officeUploadChoices;
  @service siteSettings;

  get drafts() {
    const model = this.args.outletArgs.model;
    if (
      !this.siteSettings.nextcloud_office_private_draft_folder ||
      !model ||
      model !== this.composer.model ||
      !this.nextcloudOffice.canUseComposer(model)
    ) {
      return [];
    }
    return officeDrafts(model.reply);
  }

  @action
  openDraftActions() {
    const drafts = this.drafts;
    if (!drafts.length) {
      return;
    }
    const composerModel = this.composer.model;
    this.modal.show(OfficeDrafts, {
      model: { composerModel, draftKey: composerModel.draftKey, drafts },
    });
  }

  <template>
    {{#if (or this.drafts.length this.officeUploadChoices.pendingCount)}}
      <span class="nextcloud-office-composer-actions">
        {{#if this.drafts.length}}
          <DButton
            class="btn-default nextcloud-office-private-draft-action"
            @action={{this.openDraftActions}}
            @icon="file"
            @translatedLabel={{i18n
              "nextcloud_office.draft.actions"
              count=this.drafts.length
            }}
          />
        {{/if}}
        {{#if this.officeUploadChoices.pendingCount}}
          <DButton
            class="btn-default nextcloud-office-pending-uploads"
            @action={{this.officeUploadChoices.openPending}}
            @icon="upload"
            @translatedLabel={{i18n
              "nextcloud_office.destination.pending"
              count=this.officeUploadChoices.pendingCount
            }}
          />
        {{/if}}
      </span>
    {{/if}}
  </template>
}
