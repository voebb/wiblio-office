import { getOwner } from "@ember/owner";
import { render } from "@ember/test-helpers";
import { module, test } from "qunit";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import OfficeDocumentSharers from "discourse/plugins/discourse-nextcloud-office/discourse/components/office-document-sharers";

module("Integration | Nextcloud Office | Document sharers", function (hooks) {
  setupRenderingTest(hooks);

  test("keeps ordinary avatars and offers both system logos", async function (assert) {
    const session = getOwner(this).lookup("service:session");
    const { defaultColorSchemeIsDark, darkModeAvailable } = session;
    session.setProperties({
      defaultColorSchemeIsDark: false,
      darkModeAvailable: true,
    });
    try {
      const authors = [
        { username: "sam", avatar_template: "/images/sam-{size}.png" },
        {
          username: "system",
          avatar_template: "/images/light.svg",
          dark_avatar_template: "/images/dark.svg",
        },
      ];

      await render(
        <template><OfficeDocumentSharers @authors={{authors}} /></template>
      );

      assert.dom(".avatar").exists({ count: 2 });
      assert
        .dom("img[alt='sam']")
        .hasAttribute(
          "src",
          /\/images\/sam-\d+\.png$/,
          "resolves the avatar size"
        )
        .hasAttribute("title", "sam", "identifies the sharer on hover");
      assert
        .dom("picture img")
        .hasAttribute("src", "/images/light.svg")
        .hasAttribute("aria-label", "system");
      assert.dom("source").hasAttribute("srcset", "/images/dark.svg");
    } finally {
      session.setProperties({ defaultColorSchemeIsDark, darkModeAvailable });
    }
  });

  test("keeps a custom system avatar without a dark variant", async function (assert) {
    const authors = [
      { username: "system", avatar_template: "/images/custom.png" },
    ];

    await render(
      <template><OfficeDocumentSharers @authors={{authors}} /></template>
    );

    assert.dom("picture").doesNotExist();
    assert.dom("img[alt='system']").hasAttribute("src", "/images/custom.png");
  });
});
