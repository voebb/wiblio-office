import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import { officeErrorMessage } from "../../lib/office-errors.js";
import { officeFileStem } from "../../lib/office-file-name.js";

function isNextcloud(destination) {
  return destination === "nextcloud";
}

export default class NextcloudOfficeDestination extends Component {
  @service nextcloudOffice;

  @tracked error = null;
  @tracked saving = false;
  @tracked result = null;

  formData = {
    destination: "forum",
    file_name: officeFileStem(
      this.args.model.fileName,
      this.args.model.fileType
    ),
    share_password: "",
  };

  #closed = false;
  #operationKey = this.args.model.operationKey || crypto.randomUUID();

  get extension() {
    return `.${this.args.model.fileType}`;
  }

  @action
  close() {
    this.#closed = true;
    this.args.closeModal();
  }

  @action
  async submit(data) {
    if (this.saving || this.result || this.#closed) {
      return;
    }
    if (data.destination === "forum") {
      this.close();
      return;
    }
    if (data.destination !== "nextcloud") {
      return;
    }
    const stem = officeFileStem(data.file_name, this.args.model.fileType);
    if (!stem) {
      this.error = i18n("nextcloud_office.errors.invalid_file_name");
      return;
    }
    this.error = null;
    this.saving = true;
    let result;
    try {
      result = await this.args.model.transfer(
        {
          destination: "nextcloud",
          file_name: `${stem}${this.extension}`,
          file_type: this.args.model.fileType,
          share_password: data.share_password,
        },
        this.#operationKey
      );
      if (this.#closed || this.isDestroying) {
        this.nextcloudOffice.reportDetachedResult(result);
        return;
      }
      this.result = result;
      if (await this.args.model.applyResult(result)) {
        this.close();
      } else {
        this.nextcloudOffice.reportDetachedResult(result);
      }
    } catch (error) {
      if (result) {
        this.nextcloudOffice.reportDetachedResult(result);
      }
      if (!this.#closed && !this.isDestroying) {
        this.error = officeErrorMessage(error);
      }
    } finally {
      if (!this.#closed && !this.isDestroying) {
        this.saving = false;
      }
    }
  }

  <template>
    <DModal
      class="nextcloud-office-destination nextcloud-office-document"
      @closeModal={{this.close}}
      @hideFooter={{true}}
      @title={{i18n "nextcloud_office.destination.title"}}
    >
      <:body>
        <p class="nextcloud-office-document__notice">{{i18n
            "nextcloud_office.public_link"
          }}</p>
        <p>{{@model.fileName}}</p>
        {{#if @model.resuming}}
          <p>{{i18n "nextcloud_office.resume"}}</p>
        {{/if}}
        {{#if this.result}}
          <p role="status">{{i18n
              "nextcloud_office.destination.not_replaced"
            }}</p>
          <a href={{this.result.url}} rel="noopener noreferrer" target="_blank">
            {{this.result.file_name}}
          </a>
          <DButton @action={{this.close}} @label="close" />
        {{else}}
          {{#if this.error}}
            <p class="alert alert-error" role="alert">{{this.error}}</p>
          {{/if}}
          {{#if this.saving}}
            <p role="status">{{i18n
                "nextcloud_office.destination.in_progress"
              }}</p>
          {{/if}}
          <Form
            class="nextcloud-office-document__form"
            @data={{this.formData}}
            @onSubmit={{this.submit}}
            as |form data|
          >
            <form.Field
              @format="full"
              @name="destination"
              @title={{i18n "nextcloud_office.destination.storage"}}
              @type="radio-group"
              @validation="required"
              as |field|
            >
              <field.Control disabled={{this.saving}} as |group|>
                <group.Radio @value="forum" as |radio|>
                  <radio.Title>{{i18n
                      "nextcloud_office.destination.forum"
                    }}</radio.Title>
                </group.Radio>
                <group.Radio @value="nextcloud" as |radio|>
                  <radio.Title>{{i18n
                      "nextcloud_office.destination.nextcloud"
                    }}</radio.Title>
                </group.Radio>
              </field.Control>
            </form.Field>
            {{#if (isNextcloud data.destination)}}
              <form.Field
                @format="full"
                @name="file_name"
                @title={{i18n "nextcloud_office.file_name"}}
                @type="input"
                @validation="required:trim"
                as |field|
              >
                <field.Control
                  disabled={{this.saving}}
                  @after={{this.extension}}
                />
              </form.Field>
              <form.Field
                @description={{i18n "nextcloud_office.password_hint"}}
                @format="full"
                @name="share_password"
                @title={{i18n "nextcloud_office.password"}}
                @type="input"
                as |field|
              >
                <field.Control
                  autocomplete="new-password"
                  disabled={{this.saving}}
                  @type="password"
                />
              </form.Field>
            {{/if}}
            <form.Actions>
              <form.Submit
                @disabled={{this.saving}}
                @isLoading={{this.saving}}
                @label={{if
                  (isNextcloud data.destination)
                  "nextcloud_office.destination.confirm"
                  "nextcloud_office.destination.forum"
                }}
              />
              <DButton @action={{this.close}} @label="cancel" />
            </form.Actions>
          </Form>
        {{/if}}
      </:body>
    </DModal>
  </template>
}
