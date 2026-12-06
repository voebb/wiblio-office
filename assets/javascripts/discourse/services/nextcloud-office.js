import { tracked } from "@glimmer/tracking";
import Service, { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { bind } from "discourse/lib/decorators";
import {
  composerTarget,
  sameComposerTarget,
} from "../lib/office-composer-target.js";
import { officeErrorCode } from "../lib/office-errors.js";
import { standaloneOfficeUrl } from "../lib/office-markdown.js";

export default class NextcloudOffice extends Service {
  @service appEvents;
  @service composer;
  @service siteSettings;

  @tracked lastResult = null;
  @tracked pendingOperation = null;

  #accessRequest;
  #draftPasswords = new Map();
  #uploadKeys = new Map();
  @tracked _composerAccess = null;

  willDestroy() {
    super.willDestroy(...arguments);
    this.appEvents.off("composer:open", this.refreshComposerAccess);
  }

  start() {
    this.appEvents.on("composer:open", this.refreshComposerAccess);
  }

  @bind
  async refreshComposerAccess({ model }) {
    const request = Symbol();
    this.#accessRequest = request;
    this._composerAccess = null;
    if (!this.siteSettings.nextcloud_office_category_moderators_only) {
      return;
    }

    // Core caches menu conditions separately from this service's tracked state.
    this.composer.notifyPropertyChange("popupMenuOptions");
    const target = composerTarget(model);
    if (!target) {
      return;
    }

    const draftKey = model.draftKey;
    try {
      const { allowed } = await ajax("/nextcloud-office/composer-access", {
        data: target,
      });
      if (this.#accessRequest === request && !this.isDestroying && allowed) {
        this._composerAccess = { model, draftKey, target };
        this.composer.notifyPropertyChange("popupMenuOptions");
      }
    } catch {
      // The server decides on submission; without a hint the UI stays closed.
    }
  }

  canUseComposer(model) {
    if (!this.siteSettings.nextcloud_office_category_moderators_only) {
      return true;
    }

    const access = this._composerAccess;
    return Boolean(
      access &&
      access.model === model &&
      access.draftKey === model.draftKey &&
      sameComposerTarget(access.target, composerTarget(model))
    );
  }

  async createDocument(data, operationKey, target) {
    const pending = {
      operationKey,
      fileType: data.file_type,
      fileName: data.file_name,
      ...(target && { target }),
    };
    this.pendingOperation = pending;
    try {
      const result = await ajax("/nextcloud-office/documents", {
        type: "POST",
        data: { ...data, ...target, operation_key: operationKey },
      });
      this.#accept(result);
      this.pendingOperation = null;
      return result;
    } catch (error) {
      if (
        this.pendingOperation === pending &&
        officeErrorCode(error) === "share_password_rejected"
      ) {
        this.pendingOperation = null;
      }
      throw error;
    }
  }

  async prepareDraft(data, operationKey, model) {
    const { share_password: password, ...document } = data;
    const result = await ajax("/nextcloud-office/draft-documents", {
      type: "POST",
      data: {
        ...document,
        ...this.#draftParams(operationKey, model),
        protected_share: password ? "true" : "false",
      },
    });
    if (password) {
      this.#draftPasswords.set(operationKey, password);
    }
    return result;
  }

  async publishDraft(draft, model, password) {
    const result = await ajax("/nextcloud-office/draft-documents/publish", {
      type: "POST",
      data: {
        ...this.#draftParams(draft.key, model),
        share_password: password || this.#draftPasswords.get(draft.key),
      },
    });
    this.#draftPasswords.delete(draft.key);
    this.#accept(result);
    return result;
  }

  async discardDraft(draft, model) {
    await ajax("/nextcloud-office/draft-documents/discard", {
      type: "POST",
      data: this.#draftParams(draft.key, model),
    });
    this.#draftPasswords.delete(draft.key);
  }

  async transfer(file, { insertText }) {
    const fileType = file.name.split(".").pop()?.toLowerCase();
    const uploadId = `${file.name}:${file.size}:${file.lastModified}`;
    const operationKey = this.#uploadKeys.get(uploadId) || crypto.randomUUID();
    this.#rememberUpload(uploadId, operationKey);

    const data = new FormData();
    data.append("file", file, file.name);
    data.append("file_name", file.name);
    data.append("file_type", fileType);
    data.append("operation_key", operationKey);

    const result = await ajax("/nextcloud-office/transfers", {
      type: "POST",
      data,
      processData: false,
      contentType: false,
    });
    this.#uploadKeys.delete(uploadId);
    this.#accept(result);
    insertText(standaloneOfficeUrl(result));
    return result;
  }

  async transferUpload(uploadId, data, operationKey, target) {
    const result = await ajax("/nextcloud-office/upload-transfers", {
      type: "POST",
      data: {
        ...data,
        ...target,
        upload_id: String(uploadId),
        operation_key: operationKey,
      },
    });
    this.#accept(result);
    return result;
  }

  #rememberUpload(uploadId, operationKey) {
    this.#uploadKeys.set(uploadId, operationKey);
    if (this.#uploadKeys.size > 32) {
      this.#uploadKeys.delete(this.#uploadKeys.keys().next().value);
    }
  }

  #draftParams(operationKey, model) {
    return {
      ...(this.siteSettings.nextcloud_office_category_moderators_only &&
        composerTarget(model)),
      operation_key: operationKey,
      draft_key: model.draftKey,
    };
  }

  #accept(result) {
    if (!result.success || !/^https:\/\//.test(result.url)) {
      throw new Error("invalid_office_result");
    }
    this.lastResult = result;
  }
}
