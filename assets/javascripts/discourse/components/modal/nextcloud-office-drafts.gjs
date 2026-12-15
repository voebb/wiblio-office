import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import {
  officeDrafts,
  replaceOfficeDraft,
} from "../../lib/office-draft-reference.js";
import { officeErrorMessage } from "../../lib/office-errors.js";
import { standaloneOfficeUrl } from "../../lib/office-markdown.js";

export default class NextcloudOfficeDrafts extends Component {
  @service composer;
  @service dialog;
  @service nextcloudOffice;

  @tracked busy = false;
  @tracked error;
  @tracked result;

  formData = { operation_key: this.args.model.drafts[0].key };

  @action
  async publish(data) {
    await this.#apply(data.operation_key, async (draft, model) => {
      const result = await this.nextcloudOffice.publishDraft(
        draft,
        model,
        data.share_password
      );
      if (
        this.isDestroying ||
        this.composer.model !== model ||
        model.draftKey !== this.args.model.draftKey
      ) {
        this.nextcloudOffice.reportDetachedResult(result);
        return null;
      }
      this.result = result;
      return standaloneOfficeUrl(result);
    });
  }

  @action
  async discard(operationKey) {
    await this.#apply(operationKey, async (draft, model) => {
      if (
        !(await this.dialog.confirm({
          message: i18n("nextcloud_office.draft.discard_confirm", {
            name: draft.name,
          }),
        }))
      ) {
        return null;
      }
      if (
        this.composer.model !== model ||
        model.draftKey !== this.args.model.draftKey
      ) {
        this.error = i18n("nextcloud_office.errors.reference_changed");
        return null;
      }
      await this.nextcloudOffice.discardDraft(draft, model);
      this.args.closeModal();
      return "";
    });
  }

  async #apply(key, callback) {
    if (this.busy) {
      return;
    }

    const { composerModel, draftKey } = this.args.model;
    const draft = officeDrafts(composerModel.reply).find(
      (entry) => entry.key === key
    );
    if (
      !draft ||
      this.composer.model !== composerModel ||
      composerModel.draftKey !== draftKey
    ) {
      this.error = i18n("nextcloud_office.errors.reference_changed");
      return;
    }

    this.error = null;
    this.busy = true;
    try {
      const replacement = await callback(draft, composerModel);
      if (
        replacement !== null &&
        this.composer.model === composerModel &&
        composerModel.draftKey === draftKey
      ) {
        replaceOfficeDraft(composerModel, draft, replacement);
      }
    } catch (error) {
      this.error = officeErrorMessage(error);
    } finally {
      this.busy = false;
    }
  }

  <template>
    <DModal
      class="nextcloud-office-drafts"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.draft.manage"}}
    >
      <:body>
        {{#if this.result}}
          <p role="status">{{i18n "nextcloud_office.ready"}}</p>
          <a href={{this.result.url}} rel="noopener noreferrer" target="_blank">
            {{this.result.file_name}}
          </a>
        {{else}}
          <p>{{i18n "nextcloud_office.draft.release_notice"}}</p>
          {{#if this.error}}
            <p class="alert alert-error" role="alert">{{this.error}}</p>
          {{/if}}
          <Form
            @data={{this.formData}}
            @onSubmit={{this.publish}}
            as |form data|
          >
            <form.Field
              @format="full"
              @name="operation_key"
              @title={{i18n "nextcloud_office.draft.select"}}
              @type="radio-group"
              @validation="required"
              as |field|
            >
              <field.Control disabled={{this.busy}} as |group|>
                {{#each @model.drafts as |draft|}}
                  <group.Radio @value={{draft.key}} as |radio|>
                    <radio.Title>{{draft.name}}</radio.Title>
                  </group.Radio>
                {{/each}}
              </field.Control>
            </form.Field>
            <form.Field
              @description={{i18n "nextcloud_office.password_hint"}}
              @format="full"
              @name="share_password"
              @title={{i18n "nextcloud_office.password"}}
              @type="input"
              as |field|
            >
              <field.Control autocomplete="new-password" @type="password" />
            </form.Field>
            <form.Actions>
              <form.Submit
                @disabled={{this.busy}}
                @label="nextcloud_office.draft.release"
              />
              <DButton
                @action={{fn this.discard data.operation_key}}
                @disabled={{this.busy}}
                @label="nextcloud_office.draft.discard"
              />
            </form.Actions>
          </Form>
        {{/if}}
      </:body>
    </DModal>
  </template>
}
