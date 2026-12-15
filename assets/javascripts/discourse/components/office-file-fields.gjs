import { i18n } from "discourse-i18n";

const OfficeFileFields = <template>
  {{#let @form as |form|}}
    <form.Field
      @format="full"
      @name="file_name"
      @title={{i18n "nextcloud_office.file_name"}}
      @type="input"
      @validation="required:trim"
      as |field|
    >
      <field.Control
        autofocus={{@autofocus}}
        disabled={{@saving}}
        @after={{@extension}}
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
        disabled={{@saving}}
        @type="password"
      />
    </form.Field>
  {{/let}}
</template>;

export default OfficeFileFields;
