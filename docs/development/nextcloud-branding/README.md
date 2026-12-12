# Wiblio Office · Öffentliche Freigaben

Das Stylesheet verwendet das Wiblio-Office-Logo, die Buchillustration und den
türkisen Hintergrund für die öffentliche Passwortabfrage, den Gastnamen-Dialog
und den Office-Ladebildschirm. Die öffentlichen Office-Freigaben folgen den
vorhandenen Nextcloud-Abläufen. Die normale Kontoanmeldung und die eigentliche
Dokumentansicht verwenden ihre Nextcloud-Oberfläche.

Bei öffentlichen DOCX-, XLSX-, PPTX-, ODT-, ODS- und ODP-Freigaben wird
das Logo bereits beim Aufbau des Office-Viewers gezeigt. Die Startansicht
verschwindet, sobald der Viewer die Darstellung übernimmt. Nach spätestens
acht Sekunden steht die ursprüngliche Nextcloud-Freigabeseite frei, falls
der Office-Viewer ausbleibt.

## Einrichten

Auf Nextcloud die App **Custom CSS** (`theming_customcss`) aktivieren.
Das Stylesheet wird mit beiden SVGs als eingebetteten Bildressourcen
gebaut. Das Original der Buchillustration wird farblich über CSS
getönt. Es braucht keinen separaten Asset-Host.

Die aktuelle Einstellung sichern und beim Build einlesen. Der Renderer
ergänzt oder ersetzt den markierten Wiblio-Block und erhält alle
übrigen Regeln. Die erzeugte JSON-Datei nach Nextcloud übertragen und
per `occ config:import` als Datei importieren. Der Renderer setzt auch die
Stylesheet-Version, damit Browser die aktualisierte Gestaltung laden.

```sh
occ config:app:get theming_customcss customcss > customcss-before.txt
python3 render-config.py < customcss-before.txt > wiblio-office-branding.json
occ config:import /pfad/zu/wiblio-office-branding.json
```

In einer Container-Installation laufen die beiden `occ`-Befehle im
Nextcloud-Container. Beim Import als Datei bleibt das größere
eingebettete SVG vollständig. Nach einem Update von Nextcloud die
öffentlichen Freigaben erneut auf Desktop und Mobilgeräten prüfen. Zur Rücknahme
kann die gesicherte CSS-Einstellung als Wert von
`apps.theming_customcss.customcss` wieder importiert werden.

## Sprache der Freigabeseite

Die Office-Instanz soll Deutsch und Englisch unterstützen. Für öffentliche
Freigaben wählt Nextcloud die Formularsprache anhand der Browsersprache.
`force_language` bleibt daher ungesetzt. `default_language` kann eine
Rückfallsprache für Browser ohne Sprachpräferenz festlegen.

Bei der Abnahme passwortgeschützte und ungeschützte Office-Freigaben in
getrennten Browsersitzungen mit `de-DE` und `en-US` öffnen. Passwortabfrage,
Gastnamen-Dialog und Ladebildschirm bei Desktop- und Mobilbreite prüfen. Beim
Öffnen des Editors verschwindet das Branding. Die Buchillustration enthält
deutschen Text als Teil der Grafik.

Die Selektoren für den Gastnamen-Dialog und den Ladebildschirm stammen aus
Nextcloud Office `11.1.4`, geprüft auf Nextcloud `34.0.7`.
[GuestNamePicker.vue](https://github.com/nextcloud/richdocuments/blob/v11.1.4/src/components/GuestNamePicker.vue) ·
[Office.vue](https://github.com/nextcloud/richdocuments/blob/v11.1.4/src/view/Office.vue)

[Nextcloud Custom CSS](https://apps.nextcloud.com/apps/theming_customcss) ·
[Nextcloud-Sprachkonfiguration](https://docs.nextcloud.com/server/stable/admin_manual/configuration_server/language_configuration.html)
