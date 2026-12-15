import { hash } from "@ember/helper";
import DLightDarkImg from "discourse/ui-kit/d-light-dark-img";
import dAvatar from "discourse/ui-kit/helpers/d-avatar";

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
        {{else}}
          {{dAvatar author imageSize="tiny" alt=true}}
        {{/if}}
      </span>
    {{/each}}
  </span>
</template>
