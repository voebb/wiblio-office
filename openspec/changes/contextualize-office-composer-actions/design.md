## Context

Der Composer registriert „Letztes Office-Dokument öffnen“, „Office-Entwürfe verwalten“ und „Office-Uploads prüfen“ in seinem Toolbar-Menü. Die ersten und dritten Einträge sind dauerhafte Zugänge zum Sitzungsspeicher. Die privaten Entwürfe werden bereits aus dem Markdown des aktuellen Entwurfs erkannt.

Am 11. Dezember 2026 in Dev-Core `3b41cb1b` geprüft. Der dokumentierte `PluginOutlet` `composer-after-composer-editor` liefert das aktuelle Composer-Modell. Der native Toast-Service bietet schließbare Abschlussmeldungen mit Aktionen. [Discourse-Dokumentation zu Plugin-Outlets](https://meta.discourse.org/t/using-plugin-outlet-connectors-from-a-theme-or-plugin/32727)

## Decisions

- Ein Connector unter dem Editor zeigt Freigeben und Löschen an, wenn der aktuelle Entwurf einen privaten Office-Verweis enthält und die Person die Aktion ausführen darf. Der bestehende Dialog prüft erneut Modell und Entwurfsschlüssel.
- Die bestehende Upload-Warteschlange liefert für den aktiven Entwurf offene Entscheidungen und wiederholbare Übertragungen. Eine einzelne Auswahl öffnet direkt den Zieldialog. Mehrere offene Dateien lassen sich nach Dateiname wählen. Der ursprüngliche Upload dient weiterhin als sichere Referenz.
- Eine schließbare Abschlussmeldung verwendet nur das bestätigte Nextcloud-Ergebnis. Sie bietet Öffnen und Kopieren an, wenn das Ergebnis nicht sicher eingefügt werden konnte. Einfügen bleibt an den ursprünglichen Entwurf gebunden.
- Die Freigabe privater Entwürfe beim Posten und die Wiederholung von Schreibvorgängen mit dem vorhandenen Vorgangsschlüssel bleiben Teil desselben Ablaufs.

## Risks / Trade-offs

Unterbrechungen während der Übertragung, Entwurfswechsel, entfernte Anhänge und entzogene Rechte brauchen Browser-Nachweise. Die Abschlussmeldung ist an die aktuelle Browsersitzung gebunden.
