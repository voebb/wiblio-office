## Why

Die Kategoriebox meldet bei PDF-Anhängen null Dokumente. Die Office-Liste zeigt dieselben Anhänge an. Nach dem Aufklappen erscheinen zuvor geladene Zahlen.

## What Changes

Die Kategoriebox erhält pro sichtbarer Unterkategorie die Anzahl der eindeutigen Dateien über eine gemeinsame Anfrage. Beim Öffnen lädt sie die bestehende Office-Liste für genau diese Kategorie.

## Capabilities

### New Capabilities

- `community-document-counts` liefert die Dokumentzahlen der sichtbaren direkten Unterkategorien.

### Modified Capabilities

Keine bestehenden API-Verträge ändern sich.

## Impact

Betroffen sind Kategorieabfragen und die Darstellung im Wiblio-Plugin. Keine Migration und kein Zugriff auf den entfernten Nextcloud-Server. Die Änderung der Anzeige wurde am 14. Dezember 2026 freigegeben.
