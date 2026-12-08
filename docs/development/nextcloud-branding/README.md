# Wiblio Office · Passwortseite

Das Stylesheet gestaltet die öffentliche Nextcloud-Passwortabfrage mit
dem Wiblio-Office-Logo, der Buchillustration und dem nativen Formular.
Es ist für eine von Wiblio betriebene Office-Nextcloud gedacht. Nextcloud
verwendet dieselbe Passwortseite auch für andere öffentliche Freigaben.
Die normale Kontoanmeldung und die kollaborative Bearbeitung liegen
außerhalb dieses CSS-Bereichs.

## Einrichten

Auf Nextcloud 35 die App **Custom CSS** (`theming_customcss`) aktivieren.
Das Stylesheet wird mit beiden SVGs als eingebetteten Bildressourcen
gebaut. Das Original der Buchillustration wird farblich über CSS
getönt. Es braucht keinen separaten Asset-Host.

Die aktuelle Einstellung sichern und beim Build einlesen. Der Renderer
ergänzt oder ersetzt den markierten Wiblio-Block und erhält alle
übrigen Regeln. Die erzeugte JSON-Datei nach Nextcloud übertragen und
per `occ config:import` als Datei importieren.

```sh
occ config:app:get theming_customcss customcss > customcss-before.txt
python3 render-config.py < customcss-before.txt > wiblio-office-branding.json
occ config:import /pfad/zu/wiblio-office-branding.json
```

In einer Container-Installation laufen die beiden `occ`-Befehle im
Nextcloud-Container. Beim Import als Datei bleibt das größere
eingebettete SVG vollständig. Nach einem Update von Nextcloud die
Passwortseite erneut auf Desktop und Mobilgeräten prüfen. Zur Rücknahme
kann die gesicherte CSS-Einstellung als Wert von
`apps.theming_customcss.customcss` wieder importiert werden.

[Nextcloud Custom CSS](https://apps.nextcloud.com/apps/theming_customcss)
