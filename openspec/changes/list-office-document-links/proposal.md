## Why

Die Office-Menüs im Composer bieten keinen dauerhaften Überblick. Zwei
lesende Ansichten sollen in Discourse veröffentlichte Freigaben wiederfinden.
Die persönliche Ansicht soll auch gespeicherte Entwürfe mit Office-Dokumenten
finden.

## What Changes

- Das Plugin liefert eigene Fundstellen, eigene gespeicherte Office-Entwürfe
  und Fundstellen in einer Kategorie über getrennt paginierbare Abfragen.
- Fundstellen verweisen auf den konkreten Beitrag. Entwürfe liefern den
  Discourse-Entwurfsschlüssel für die Wiederaufnahme im Composer.
- Die Gestaltung und der Austausch der bestehenden Composer-Menüs folgen
  nach dem Entwurf der Oberfläche. Die Abfragen ändern keine Freigaben.

## Capabilities

### New Capabilities

- `office-document-links`: Sitzungsgebundene Abfragen für die persönliche
  Liste und das Kategorieverzeichnis.

### Modified Capabilities

Keine.

## Impact

Plugin-Routen, Link- und Entwurfsabfragen und Request-Tests. Verwendet die
bestehenden Daten in Discourse und macht keine Anfragen an Nextcloud.
