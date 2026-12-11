import { LinkTo } from "@ember/routing";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import OfficeDocumentsList from "../../components/office-documents-list.gjs";

export default <template>
  <section
    aria-labelledby="office-files-title"
    class="office-category-documents"
  >
    <LinkTo class="office-profile-files-back" @route="userActivity.topics">
      {{dIcon "arrow-left"}}
      <span>{{i18n "nextcloud_office.personal_documents.back_to_topics"}}</span>
    </LinkTo>
    <h2 id="office-files-title">{{i18n
        "nextcloud_office.personal_documents.title"
      }}</h2>
    <OfficeDocumentsList
      @emptyMessage="nextcloud_office.personal_documents.empty"
      @endpoint="/nextcloud-office/my-documents.json"
    />
  </section>
</template>
