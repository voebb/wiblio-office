import { getOwner } from "@ember/owner";
import {
  click,
  fillIn,
  settled,
  triggerEvent,
  visit,
} from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import { i18n } from "discourse-i18n";
import OfficeDocument from "discourse/plugins/discourse-nextcloud-office/discourse/components/modal/nextcloud-office-document";

acceptance("Nextcloud Office | Document dialog", function (needs) {
  needs.user();
  needs.settings({ nextcloud_office_enabled: true });

  let calls;
  let fail;
  let rejectPassword;
  let switchDraft;
  let inserted;
  let composer;
  let requests;
  let transferBodies;
  let transferFail;
  let appEvents;

  function captureInsertion(text) {
    inserted.push(text);
  }

  needs.hooks.afterEach(() => {
    appEvents?.off("composer:insert-text", captureInsertion);
    appEvents = null;
  });

  needs.hooks.beforeEach(() => {
    calls = 0;
    fail = false;
    rejectPassword = false;
    switchDraft = false;
    inserted = [];
    requests = [];
    transferBodies = [];
    transferFail = false;
  });

  needs.pretender((server, helper) => {
    server.post("/nextcloud-office/documents", (request) => {
      calls++;
      requests.push(new URLSearchParams(request.requestBody));
      if (fail) {
        return helper.response(502, { error_code: "operation_unknown" });
      }
      if (rejectPassword) {
        return helper.response(422, { error_code: "share_password_rejected" });
      }
      if (switchDraft) {
        composer.model = { draftKey: "another-draft" };
      }
      const hasPassword = Boolean(requests.at(-1).get("share_password"));
      return helper.response({
        success: true,
        operation_key: requests.at(-1).get("operation_key"),
        file_name: "Plan.docx",
        file_type: "docx",
        has_password: hasPassword,
        url: hasPassword
          ? "https://cloud.example.com/s/SyntheticToken"
          : "https://cloud.example.com/index.php/apps/richdocuments/public?shareToken=SyntheticToken",
      });
    });

    server.post("/nextcloud-office/transfers", (request) => {
      const body = request.requestBody;
      transferBodies.push({
        operationKey: body.get("operation_key"),
        fileName: body.get("file_name"),
        fileType: body.get("file_type"),
        hasFile: body.get("file") instanceof File,
      });
      if (transferFail) {
        return helper.response(502, { error_code: "operation_unknown" });
      }
      const fileName = body.get("file_name");
      return helper.response({
        success: true,
        operation_key: body.get("operation_key"),
        file_name: fileName,
        file_type: body.get("file_type"),
        has_password: false,
        url: "https://cloud.example.com/index.php/apps/richdocuments/public?shareToken=TransferToken",
      });
    });
  });

  async function openDialog(
    context,
    fileName = "Plan.docx",
    fileType = "docx"
  ) {
    await visit("/");
    const owner = getOwner(context);
    appEvents?.off("composer:insert-text", captureInsertion);
    appEvents = owner.lookup("service:app-events");
    appEvents.on("composer:insert-text", captureInsertion);
    composer = owner.lookup("service:composer");
    composer.model = { draftKey: "original-draft" };
    owner.lookup("service:modal").show(OfficeDocument, {
      model: {
        fileType,
        fileName,
        ...owner.lookup("service:nextcloud-office").pendingOperation,
        toolbarEvent: { addText: (text) => inserted.push(text) },
      },
    });
    await settled();
  }

  test("keeps recovery and draft actions out of an empty composer", async function (assert) {
    await visit("/latest");
    await click("#create-topic");
    await click(".toolbar-menu__options-trigger");

    assert.dom("button[data-name='nextcloud-office-docx']").exists();
    for (const name of ["last-result", "upload-history", "drafts"]) {
      assert.dom(`button[data-name='nextcloud-office-${name}']`).doesNotExist();
    }
    assert.dom(".nextcloud-office-composer-actions").doesNotExist();
    assert.strictEqual(calls, 0);
  });

  test("offers draft actions only while a private file is in the current draft", async function (assert) {
    await visit("/latest");
    await click("#create-topic");
    const owner = getOwner(this);
    owner.lookup(
      "service:site-settings"
    ).nextcloud_office_private_draft_folder = "SyntheticDrafts";
    const active = owner.lookup("service:composer").model;
    assert.dom(".nextcloud-office-private-draft-action").doesNotExist();

    active.set(
      "reply",
      "[Private.docx](/nextcloud-office/draft-ref/SyntheticKey)"
    );
    await settled();
    await click(".nextcloud-office-private-draft-action");
    assert.dom(".nextcloud-office-drafts").includesText("Private.docx");
    await click(".nextcloud-office-drafts .modal-close");

    active.set("reply", "A draft without the private file.");
    await settled();
    assert.dom(".nextcloud-office-private-draft-action").doesNotExist();
  });

  test("creates a document with an optional password and inserts one native link", async function (assert) {
    await openDialog(this);
    assert
      .dom('.nextcloud-office-document input[name="file_name"]')
      .isFocused("the primary field receives focus");
    assert
      .dom('.nextcloud-office-document input[name="share_password"]')
      .hasAttribute("type", "password");
    await fillIn(
      '.nextcloud-office-document input[name="share_password"]',
      "synthetic-password"
    );
    await click('.nextcloud-office-document button[type="submit"]');

    assert.strictEqual(calls, 1);
    assert.strictEqual(requests[0].get("share_password"), "synthetic-password");
    assert.deepEqual(inserted, [
      "\n\nhttps://cloud.example.com/s/SyntheticToken\n\n",
    ]);
    assert.dom(".nextcloud-office-document").doesNotExist();
  });

  test("submitting twice while saving sends one mutation", async function (assert) {
    await openDialog(this);
    const form = document.querySelector(".nextcloud-office-document form");
    await Promise.all([
      triggerEvent(form, "submit"),
      triggerEvent(form, "submit"),
    ]);
    await settled();

    assert.strictEqual(calls, 1);
    assert.strictEqual(inserted.length, 1);
  });

  test("cancel sends no mutation", async function (assert) {
    await openDialog(this);
    await click(".nextcloud-office-document .modal-close");
    assert.strictEqual(calls, 0);
    assert.deepEqual(inserted, []);
  });

  test("retries an uncertain outcome with the same operation key", async function (assert) {
    fail = true;
    await openDialog(this);
    await fillIn(
      '.nextcloud-office-document input[name="file_name"]',
      "My edited name.docx"
    );
    await click('.nextcloud-office-document button[type="submit"]');
    assert
      .dom('.nextcloud-office-document [role="alert"]')
      .hasText(
        "The office operation is not yet confirmed. Retry the same request to check its outcome."
      );
    assert.deepEqual(inserted, []);
    fail = false;
    await click(".nextcloud-office-document .modal-close");
    await openDialog(this, "New suggestion_2026-11-07.docx");
    assert
      .dom('.nextcloud-office-document input[name="file_name"]')
      .hasValue("My edited name");
    assert
      .dom('.nextcloud-office-document input[name="share_password"]')
      .hasValue("");
    await click('.nextcloud-office-document button[type="submit"]');
    assert.strictEqual(calls, 2);
    assert.strictEqual(
      requests[0].get("operation_key"),
      requests[1].get("operation_key")
    );
    assert.strictEqual(inserted.length, 1);
  });

  test("shows the password guidance and accepts a correction after a policy rejection", async function (assert) {
    const dialog = ".nextcloud-office-document";
    const passwordInput = `${dialog} input[name="share_password"]`;
    rejectPassword = true;
    await openDialog(this);
    assert
      .dom(dialog)
      .includesText(
        i18n("nextcloud_office.password_hint"),
        "shows the password guidance before submission"
      );

    await fillIn(passwordInput, "synthetic-rejected");
    await click(`${dialog} button[type="submit"]`);
    assert
      .dom(`${dialog} [role="alert"]`)
      .hasText(
        i18n("nextcloud_office.errors.share_password_rejected"),
        "explains that Nextcloud rejected the password"
      );
    assert.deepEqual(inserted, [], "leaves the composer untouched");

    rejectPassword = false;
    await fillIn(passwordInput, "synthetic-accepted");
    await click(`${dialog} button[type="submit"]`);
    assert.strictEqual(calls, 2, "allows another attempt in the same dialog");
    assert.strictEqual(
      requests[1].get("operation_key"),
      requests[0].get("operation_key"),
      "continues with the same key"
    );
    assert.strictEqual(inserted.length, 1, "inserts the protected link once");
  });

  test("rejects whitespace and invisible-only names before any mutation", async function (assert) {
    await openDialog(this);
    for (const fileName of ["", " \u00A0\t ", "\u200B\uFEFF"]) {
      await fillIn(
        '.nextcloud-office-document input[name="file_name"]',
        fileName
      );
      await triggerEvent(
        document.querySelector(".nextcloud-office-document form"),
        "submit"
      );
      assert.strictEqual(calls, 0);
      assert.dom(".nextcloud-office-document").exists();
    }
    assert.deepEqual(inserted, []);
    assert
      .dom('.nextcloud-office-document [role="alert"]')
      .hasText("The file name is invalid.");
  });

  [
    ["docx", "Create a Word document"],
    ["xlsx", "Create an Excel spreadsheet"],
    ["pptx", "Create a PowerPoint presentation"],
  ].forEach(([format, title]) => {
    test(`shows a fixed ${format} suffix and submits it exactly once`, async function (assert) {
      await openDialog(this, `Plan.${format}`, format);
      assert
        .dom(".nextcloud-office-document .d-modal__title-text")
        .hasText(title);
      assert
        .dom('.nextcloud-office-document input[name="file_name"]')
        .hasValue("Plan");
      assert
        .dom(".nextcloud-office-document .form-kit__after-input")
        .hasText(`.${format}`);
      assert
        .dom(".nextcloud-office-document .form-kit__actions button")
        .exists({ count: 2 });
      await fillIn(
        '.nextcloud-office-document input[name="file_name"]',
        `Edited.${format}.${format}`
      );
      await click('.nextcloud-office-document button[type="submit"]');
      assert.strictEqual(requests[0].get("file_name"), `Edited.${format}`);
      assert.strictEqual(requests[0].get("file_type"), format);
    });
  });

  test("keeps the result available without touching another draft", async function (assert) {
    switchDraft = true;
    await openDialog(this);
    await click('.nextcloud-office-document button[type="submit"]');
    assert.deepEqual(inserted, []);
    assert
      .dom(".nextcloud-office-document a")
      .hasAttribute(
        "href",
        "https://cloud.example.com/index.php/apps/richdocuments/public?shareToken=SyntheticToken"
      );
    await click(".nextcloud-office-document .modal-close");
    assert.dom(".fk-d-default-toast").includesText("Plan.docx");
    assert.dom(".nextcloud-office-result-open").exists();
    assert.dom(".nextcloud-office-result-copy").exists();
  });

  test("transfers all six Office formats as multipart and inserts one link each", async function (assert) {
    await visit("/");
    const office = getOwner(this).lookup("service:nextcloud-office");
    const formats = ["docx", "xlsx", "pptx", "odt", "ods", "odp"];
    const insert = (markdown) => inserted.push(markdown);

    for (const format of formats) {
      const file = new File(["synthetic"], `Upload.${format}`, {
        type: "application/octet-stream",
      });
      await office.transfer(file, { insertText: insert });
    }

    assert.strictEqual(transferBodies.length, 6);
    assert.deepEqual(
      inserted,
      formats.map(
        () =>
          "\n\nhttps://cloud.example.com/index.php/apps/richdocuments/public?shareToken=TransferToken\n\n"
      )
    );
    for (const body of transferBodies) {
      assert.true(body.hasFile, "sends the file bytes");
      assert.strictEqual(body.fileType, body.fileName.split(".").pop());
      assert.true(Boolean(body.operationKey), "sends a key");
    }
  });

  test("reports a failed transfer without inserting a link and reuses its key", async function (assert) {
    await visit("/");
    const office = getOwner(this).lookup("service:nextcloud-office");
    const makeFile = () =>
      new File(["synthetic"], "Upload.odt", {
        type: "application/octet-stream",
        lastModified: 1_700_000_000_000,
      });

    transferFail = true;
    let rejected = false;
    try {
      await office.transfer(makeFile(), {
        insertText: (markdown) => inserted.push(markdown),
      });
    } catch {
      rejected = true;
    }
    assert.true(rejected, "propagates the failure to the caller");
    assert.deepEqual(inserted, []);

    transferFail = false;
    await office.transfer(makeFile(), {
      insertText: (markdown) => inserted.push(markdown),
    });

    const keyOf = (body) => body.operationKey;
    assert.strictEqual(transferBodies.length, 2);
    assert.strictEqual(inserted.length, 1);
    assert.strictEqual(
      keyOf(transferBodies[0]),
      keyOf(transferBodies[1]),
      "the retried File keeps its operation key"
    );
  });
});
