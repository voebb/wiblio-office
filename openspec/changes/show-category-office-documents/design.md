## Context

Die Lese-API aus `list-office-document-links` liefert die Fundstellen in
sichtbaren Beiträgen. Der Entwurf für den Dialog sieht einen Dokument-Button
in der Kategorienavigation und eine Tabelle vor.

Am 11. Dezember 2026 wurden der Outlet `before-create-topic-button`,
`DModal`, `DButton` und die Tabellenstile `d-table` auf Core `05445c3bf99`
und `e562694f3bb` geprüft. Der [Discourse-Leitfaden zu Connectoren](https://meta.discourse.org/t/using-plugin-outlet-connectors-from-a-theme-or-plugin/32727)
beschreibt die verwendete Übergabe per `@outletArgs`.

## Goals / Non-Goals

- Dokumente aus der ausgewählten Kategorie finden und konkrete Beiträge öffnen.
- Die Freigabe, deren Erstellungsdatum im Forum und die teilenden Personen
  aus den sichtbaren Fundstellen ableiten.
- Die persönliche Ansicht folgt separat.

## Decisions

- `GET /nextcloud-office/categories/:category_id/documents.json` gruppiert nach
  `reference_id`, dedupliziert Beiträge
  und Personen und paginiert ganze Freigaben. Der Cursor folgt der neuesten
  sichtbaren Linkreferenz einer Freigabe. Die sichtbaren Links der Kategorie
  werden dafür in begrenzten Datenbank-Batches ausgewertet. Der bestehende
  Endpunkt `document-links.json` liefert weiterhin einzelne Fundstellen.
- Der Dialog „Dokumente in dieser Auswahl“ liest `noSubcategories` aus dem
  aktuellen Routenmodell. Mit `include_subcategories=true` erweitert der
  Endpunkt die Abfrage wie Discourse um lesbare Unterkategorien. Die
  Beitragsliste enthält die Standard-Kategorie-Badges der Fundstellen.
- „Erstellt“ ist das älteste Erstellungsdatum der sichtbaren Beiträge zu
  dieser Freigabe. „Aktivität im Forum“ ist die jüngste Erstellung oder
  Revision dieser Beiträge. Die OCS-Freigabe-API liefert kein dokumentiertes
  Feld für das letzte Öffnen eines öffentlichen Dokuments.
  [Nextcloud OCS Share API](https://docs.nextcloud.com/server/stable/developer_manual/client_apis/OCS/ocs-share-api.html)
- Der Dialog verwendet die Standardkomponenten und Theme-Schriftgrößen.
  Die Beitragslinks und Avatare stehen nebeneinander und brechen bei Bedarf um.

## Risks / Trade-offs

- Sichtbare Fundstellen werden pro Kategorieabfrage vollständig ausgewertet,
  damit auch bei weiteren Seiten das älteste Datum und alle teilenden
  Personen in der ersten Zeile der Freigabe enthalten sind. Der Aufwand
  wächst mit der Zahl der Linkkandidaten in der Kategorie.
- Unterschiedliche Nextcloud-Freigaben derselben Datei bleiben getrennte Zeilen.
