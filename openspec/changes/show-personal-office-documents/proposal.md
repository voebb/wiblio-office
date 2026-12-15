## Why

Wer eine Office-Freigabe in Wiblio geteilt hat, soll sie im eigenen Profil wiederfinden. Der Kategoriedialog liefert bereits das passende Layout mit Dateinamen, Daten und Beitragslinks.

## What Changes

- „Dateien“ steht als Button direkt über der Themenliste des eigenen Profils.
- Im Profilbereich des Benutzermenüs führt „Dateien“ vor „Abmelden“ zur selben Seite.
- Pro eigener Freigabe erscheint eine Zeile mit Dateiname, Erstellungsdatum und letzter Aktivität im Forum. Darunter stehen die sichtbaren eigenen Fundstellen.
- Die Themenseite verwendet einen vorhandenen Plugin-Outlet. Das Benutzermenü verwendet die Plugin-API `addQuickAccessProfileItem`.

## Capabilities

### New Capabilities

- `personal-office-documents`: persönliche Übersicht über veröffentlichte eigene Office-Freigaben.

### Modified Capabilities

Keine.

## Impact

Die Änderung betrifft Office-Plugin, Profilnavigation und Benutzermenü. Die Auswertung nutzt die vorhandenen Beitragsdaten und Discourse-Leserechte. Die Umsetzung benötigt einen unveränderten Discourse-Core.
