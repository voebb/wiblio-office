## Why

In einer Kategorie sollen geteilte Office-Dokumente wieder auffindbar sein.
Wer denselben Link in mehreren Beiträgen teilt, soll eine gemeinsame Zeile
mit allen sichtbaren Fundstellen sehen.

## What Changes

- Ein Dokument-Button neben „Neues Thema“ öffnet die Kategorieübersicht.
- Pro Freigabe zeigt die Übersicht alle sichtbaren Beitragslinks, die Avatare
  der teilenden Personen und die Daten der Beiträge.
- Die Kategorieansicht verwendet die vorhandenen Discourse-Leserechte.

## Capabilities

### New Capabilities

- `category-office-documents`: Discourse-Ansicht für Freigaben in einer Kategorie.

### Modified Capabilities

Keine archivierte Capability.

## Impact

Kategorie-Endpunkt, Discourse-Connector, Modal und Plugin-Übersetzungen.
Der Endpunkt benötigt weder eine Schemaänderung noch Nextcloud-Telemetrie.
