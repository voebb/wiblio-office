import { i18n } from "discourse-i18n";
import OfficeDocumentsList from "../../components/office-documents-list.gjs";

export default <template>
  <section
    aria-labelledby="office-files-title"
    class="office-category-documents"
  >
    <h2 id="office-files-title">{{i18n
        "nextcloud_office.personal_documents.title"
      }}</h2>
    <OfficeDocumentsList
      @emptyMessage="nextcloud_office.personal_documents.empty"
      @endpoint="/nextcloud-office/my-documents.json"
    />
  </section>
</template>
