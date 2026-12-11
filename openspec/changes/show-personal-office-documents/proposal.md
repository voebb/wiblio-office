## Why

Wer eine Office-Freigabe in Wiblio geteilt hat, soll sie im eigenen Profil wiederfinden. Der Kategoriedialog liefert bereits das passende Layout mit Dateinamen, Daten und Beitragslinks.

## What Changes

- „Dateien“ steht als Button direkt über der Themenliste des eigenen Profils.
- Im Profilbereich des Benutzermenüs führt „Dateien“ direkt über „Entwürfe“ zur selben Seite.
- Pro eigener Freigabe erscheint eine Zeile mit Dateiname, Erstellungsdatum und letzter Aktivität im Forum. Darunter stehen die sichtbaren eigenen Fundstellen.
- Die Themenseite verwendet einen vorhandenen Plugin-Outlet. Der lokale Discourse-Core erhält einen Menü-Outlet vor „Entwürfe“.

## Capabilities

### New Capabilities

- `personal-office-documents`: persönliche Übersicht über veröffentlichte eigene Office-Freigaben.

### Modified Capabilities

Keine.

## Impact

Die Änderung betrifft Office-Plugin, Profilnavigation und Benutzermenü. Die Auswertung nutzt die vorhandenen Beitragsdaten und Discourse-Leserechte. Der Menü-Outlet wird als lokaler Wiblio-Patch geführt und bei Core-Updates erneut geprüft.
