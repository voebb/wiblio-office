import EmberObject from "@ember/object";
import { getOwner } from "@ember/owner";
import { click, settled, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import NextcloudOfficeEnd from "discourse/plugins/discourse-nextcloud-office/discourse/components/modal/nextcloud-office-end";

acceptance("Nextcloud Office | Import attachment", function (needs) {
  needs.user();
  needs.settings({ nextcloud_office_enabled: true });

  const first = "b".repeat(64);
  const second = "c".repeat(64);
  const inventory = {
    post_version: 4,
    raw_digest: "a".repeat(64),
    collaborations: [
      {
        url_digest: first,
        url: "https://cloud.example.com/s/FirstToken",
        state: "active",
      },
      {
        url_digest: second,
        url: "https://cloud.example.com/s/SecondToken",
        state: "active",
      },
    ],
  };

  let bodies;
  let failCode;

  needs.hooks.beforeEach(() => {
    bodies = [];
    failCode = null;
  });

  needs.pretender((server, helper) => {
    server.post(
      "/nextcloud-office/posts/902/office-collaboration-endings",
      (request) => {
        bodies.push(new URLSearchParams(request.requestBody));
        if (failCode) {
          return helper.response(failCode === "operation_unknown" ? 502 : 409, {
            error_code: failCode,
          });
        }
        return helper.response({
          success: true,
          state: "ended",
          file_name: "Second.docx",
          upload_id: 77,
          post_version: 5,
        });
      }
    );
  });

  async function openDialog(context) {
    await visit("/");
    getOwner(context)
      .lookup("service:modal")
      .show(NextcloudOfficeEnd, {
        model: {
          post: EmberObject.create({ id: 902, topic: null }),
          inventory,
        },
      });
    await settled();
  }

  test("imports the selected link and sends its expected post state", async function (assert) {
    await openDialog(this);
    assert
      .dom(".nextcloud-office-end input[type='radio']")
      .exists({ count: 2 });
    assert
      .dom(".nextcloud-office-end")
      .includesText("The Nextcloud file and its shares stay unchanged.");
    await click(`.nextcloud-office-end input[value="${second}"]`);
    assert.strictEqual(bodies.length, 0);
    await click('.nextcloud-office-end button[type="submit"]');
    assert.strictEqual(bodies.length, 1);
    assert.strictEqual(bodies[0].get("url_digest"), second);
    assert.strictEqual(bodies[0].get("expected_version"), "4");
    assert.strictEqual(bodies[0].get("expected_raw_digest"), "a".repeat(64));
    assert.true(Boolean(bodies[0].get("operation_key")));
    assert.dom(".nextcloud-office-end [role='status']").exists();
  });

  test("cancel sends no mutation", async function (assert) {
    await openDialog(this);
    await click(".nextcloud-office-end .modal-close");
    assert.strictEqual(bodies.length, 0);
    assert.dom(".nextcloud-office-end").doesNotExist();
  });

  test("retries the same import when the outcome is unknown", async function (assert) {
    failCode = "operation_unknown";
    await openDialog(this);
    await click(`.nextcloud-office-end input[value="${second}"]`);
    const submit = '.nextcloud-office-end button[type="submit"]';
    await click(submit);

    assert.dom(submit).hasText("Retry import", "the dialog offers a retry");
    assert
      .dom(".nextcloud-office-end .form-kit__control-radio-group")
      .isDisabled("the selection is locked to the original request");
    failCode = null;
    await click(submit);

    assert.deepEqual(
      [...bodies[1]],
      [...bodies[0]],
      "the retry sends the identical request payload"
    );
    assert
      .dom(".nextcloud-office-end [role='status']")
      .includesText(
        "The attachment was saved",
        "the dialog confirms the import"
      );
  });

  test("explains why a protected share cannot be imported", async function (assert) {
    failCode = "share_download_unavailable";
    await openDialog(this);
    await click('.nextcloud-office-end button[type="submit"]');
    assert
      .dom('.nextcloud-office-end [role="alert"]')
      .includesText("This link could not be downloaded publicly.");
    assert.dom(".nextcloud-office-end p[role='status']").doesNotExist();
  });
});
