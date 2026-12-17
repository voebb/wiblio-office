import { hash } from "@ember/helper";
import { avatarUrl, translateSize } from "discourse/lib/avatar-utils";
import DLightDarkImg from "discourse/ui-kit/d-light-dark-img";

const avatarSize = translateSize("tiny");

export default <template>
  <span class="office-category-documents__avatars">
    {{#each @authors key="username" as |author|}}
      <span class="office-category-documents__sharer">
        {{#if author.dark_avatar_template}}
          <DLightDarkImg
            aria-label={{author.username}}
            class="avatar"
            role="img"
            title={{author.username}}
            @darkImg={{hash url=author.dark_avatar_template}}
            @lightImg={{hash url=author.avatar_template}}
          />
        {{else if author.avatar_template}}
          {{! Discourse 2026.10's dAvatar always emits an empty alt. }}
          <img
            alt={{author.username}}
            class="avatar"
            height={{avatarSize}}
            src={{avatarUrl author.avatar_template avatarSize}}
            title={{author.username}}
            width={{avatarSize}}
          />
        {{/if}}
      </span>
    {{/each}}
  </span>
</template>
