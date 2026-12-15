import { click, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import { i18n } from "discourse-i18n";

for (const enabled of [true, false]) {
  acceptance(`Nextcloud Office | Profile menu ${enabled}`, function (needs) {
    needs.user({ username: "eviltrout" });
    needs.settings({ nextcloud_office_enabled: enabled });

    test("shared files link follows the Office setting", async function (assert) {
      await visit("/");
      await click(".header-dropdown-toggle.current-user button");
      await click("#user-menu-button-profile");
      const link = assert.dom(
        '#quick-access-profile a[href="/u/eviltrout/activity/files"]'
      );
      if (enabled) {
        link.exists({ count: 1 }, "current user has a single files link");
        link.hasText(
          i18n("nextcloud_office.personal_documents.title"),
          "the files label is translated"
        );
      } else {
        link.doesNotExist("disabled Office contributes no link");
      }
    });
  });
}
