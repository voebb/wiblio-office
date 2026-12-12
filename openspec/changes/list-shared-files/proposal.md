## Why

Die Dateilisten im Kategorien-Modal und im persönlichen Profil zeigen bisher
Nextcloud-Freigaben. Wer eine reguläre Datei in einem Beitrag teilt, soll sie in
denselben Listen wiederfinden und am Symbol erkennen. Nextcloud-Freigaben
erhalten direkt am Namen einen Zugriff zum Öffnen im neuen Tab.

## What Changes

- „Geteilte Dateien“ im Kategorien-Modal, im eigenen Profil, auf der Dateiseite
  und im Eintrag oberhalb von „Entwürfe“ im User-Menü.
- Dateinamen mit bekannter Endung erscheinen ohne diese Endung. Die Listen
  verwenden den bekannten Dateityp weiter für das passende Symbol.
- „Öffnen“ mit Pfeil nach außen steht direkt neben dem Dateinamen einer
  Nextcloud-Freigabe.
- Veröffentlichte DOCX-, XLSX-, PPTX- und PDF-Anhänge erscheinen mit einem
  zurückhaltenden Upload-Symbol am Dateinamen. Die Beitragslinks führen
  zu den Anhängen.

## Capabilities

### New Capabilities

- `shared-files`: Gemeinsame Darstellung von Nextcloud-Freigaben und
  Forum-Anhängen in den vorhandenen Listen.

### Modified Capabilities

## Impact

Rails-Abfragen und Routing im Office-Plugin, gemeinsame Glimmer-Dateiliste,
Übersetzungen und profilbezogene Beschriftungen. Die Abfragen und der neue
Öffnen-Link müssen die jeweils aktuellen Discourse-Leserechte anwenden.
