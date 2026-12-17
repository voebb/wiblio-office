# Verifikation: Discourse Nextcloud Office

Der vollständige lokale Einstieg ist `bash script/check`; `--fast` führt
Lint und Typprüfung, RuboCop, strikte OpenSpec-Validierung, Whitespace- und
Paketprüfung durch. Der Vollcheck baut zusätzlich die Plugin-Assets und
führt Backend-RSpec, Chromium-Systemtests und QUnit aus. Die isolierte
Umgebung und Befehle sind in [Lokale Tests](local-tests.md) dokumentiert.

## Vorabversion 0.2.0-rc.1 vom 17. Dezember 2026

Die Mindestversion in `plugin.rb` ist Discourse `2026.10.0`.
Die [Office-CI](../../.github/workflows/discourse-plugin.yml) prüft
Pushes auf `main` und Pull Requests nach `main` gegen den festen Core-Commit
[`d89a9f5c051c`](https://github.com/discourse/discourse/commit/d89a9f5c051c2cccd37158d6f3e14ddfd707eba1)
aus `2026.12.0-latest`. Für Pushes und Pull Requests auf
`d-compat/YYYY.M` verwendet sie den jeweiligen Branch `release/YYYY.M`.

Der [Kompatibilitätsworkflow](../../.github/workflows/d-compat-branch.yml)
stammt aus der [gemeinsamen Vorlage](https://github.com/voebb/discourse-workflows/blob/main/templates/d-compat-branch.yml.in).
Sobald `main` der Standardbranch ist, prüft er montags um 02:17 Uhr UTC
die neueste stabile Discourse-Reihe ab `2026.10`. Fehlt der Branch,
testet er zuerst den Stand von `main` gegen den ermittelten Core-Commit.
Nach erfolgreichem Test legt er den Branch an und startet dessen CI.
Bestehende Branches prüft er ohne sie zu verschieben. Ältere Reihen
müssen bei der Ersteinrichtung separat angelegt und geprüft werden.

Mit Wiblio bestanden auf diesem Core-Stand alle 354 RSpec-Beispiele
einschließlich der Chromium-Systemtests und alle 76 QUnit-Tests. Die
Prüfung verwendete synthetische Dokumente. Die elf Beispiele für
geschützte Handouts brauchen das Wiblio-Hauptplugin.

Für die eigenständige Installation liefen die Tests zusätzlich auf
[Discourse 2026.10.0](https://github.com/discourse/discourse/commit/05445c3bf999c5502ccbe1e13539a15e88d9c9a9)
und dem am Prüftag aktuellen
[Release-Stand 2026.11](https://github.com/discourse/discourse/commit/2a7c6c781e14e90a67931e4b22b668f9ed086637).
Auf beiden Ständen bestanden je 354 von 365 RSpec-Beispielen einschließlich
der Chromium-Systemtests. Die elf Wiblio-Beispiele wurden jeweils übersprungen.
Auf 2026.10 bestanden alle 76 QUnit-Tests in Firefox 157 und auf 2026.11
alle 76 in Chrome 156. Chrome konnte den QUnit-Lauf im lokalen 2026.10-
Container wegen der fehlenden Browser-Sandbox nicht starten. Firefox zeigte
zunächst zwei fehlende Alternativtexte. Nach der [Korrektur für
2026.10](upstream-sources.md#referenzen) prüfen die Tests zusätzlich die
Auflösung der Bildgröße und den Namen im Tooltip.

Die statischen Prüfungen umfassten JavaScript, CSS, TypeScript, Prettier,
RuboCop mit der Plugin-Konfiguration, 18 OpenSpec-Prüfungen und
`git diff --check`. Das geprüfte Laufzeitarchiv enthält 91 Dateien
einschließlich der drei Vorlagen. Gegenüber `6aa78d6` bleiben alle
acht Schlüssel, Vorgabewerte und Validierungsregeln erhalten.

## Anzeigenamen von Wiblio Office im Adminbereich

Am 17.12.2026 mit der Dev-Version von Discourse `d89a9f5c051c` geprüft.
Die acht Schlüssel unter `nextcloud_office_*` bleiben für gespeicherte Werte
und die Plugin-API erhalten. Eine neue Einstellung braucht in beiden
Server-Sprachdateien einen Anzeigenamen unter `nextcloud_office.setting_labels`
und eine Beschreibung unter `site_settings`.

Die [Einstellungsliste](https://github.com/discourse/discourse/blob/d89a9f5c051c2cccd37158d6f3e14ddfd707eba1/lib/site_setting_extension.rb)
liefert der Admin-Suche die Grunddaten vor dem Aufruf von
`site_setting_result`. Das Plugin übersetzt deshalb nur seine eigenen Namen
vor dem sprachunabhängigen Cache und ergänzt sie als Suchbegriffe.
`spec/lib/discourse_nextcloud_office/site_setting_labels_spec.rb` prüft
Sprachwechsel, Suche und den deaktivierten Zustand.
`spec/system/filter_office_settings_spec.rb` prüft die Anzeige und den Filter
auf Deutsch und Englisch im Browser.

## Blocker für `harden-office-lifecycle-and-ui`: atomarer Löschschutz

Quellprüfung vom 23. November 2026, Nextcloud v35.0.2: Der
[SabreDAV-Server](https://github.com/nextcloud/3rdparty/blob/v35.0.2/sabre/dav/lib/DAV/Server.php#L452-L472)
prüft `If-Match` vor Aufruf des DELETE-Handlers. Der
[Handler](https://github.com/nextcloud/3rdparty/blob/v35.0.2/sabre/dav/lib/DAV/CorePlugin.php#L274-L284)
gibt beim Löschen keinen ETag weiter. Nextclouds
[DAV-LockPlugin](https://github.com/nextcloud/server/blob/v35.0.2/apps/dav/lib/Connector/Sabre/LockPlugin.php#L37-L62)
sperrt an dieser Stelle nur bei PUT. Die
[Dateisystemoperation](https://github.com/nextcloud/server/blob/v35.0.2/lib/private/Files/View.php#L1202-L1235)
erwirbt beim DELETE erst später eine Sperre, ohne den ETag erneut zu prüfen.
Damit ist kein atomisches Löschen genau der übernommenen Version belegt.
Stattdessen übernimmt das Plugin eine Version als neuen Discourse-Anhang und
lässt die Nextcloud-Datei und alle Freigaben unverändert.

## Automatisierte Nachweise

- `script/local-core` bleibt auf Discourse 2026.10.0
  (`05445c3bf999c5502ccbe1e13539a15e88d9c9a9`). Der lokale Backend-Lauf
  am 15. Dezember 2026 umfasste 317 Beispiele ohne Fehler, davon neun
  ausstehende Integrationstests ohne das Wiblio-Hauptplugin.
- GitHub Actions verwendet als `core_ref` den unveränderten Discourse-Stand
  von Wiblio Dev und Team vom 15. Dezember 2026
  (`d89a9f5c051c2cccd37158d6f3e14ddfd707eba1`). Lokal bestanden auf
  diesem Stand 76 QUnit-Tests und 336 von 345 RSpec-Beispielen. Die übrigen
  neun bestanden separat mit geladenem Wiblio-Hauptplugin (`0c5c7a4`).
  Beide Core-Versionen erzeugten identische Schema-Kommentare für die drei
  Office-Modelle. Den Status der GitHub-Läufe zeigt [Actions](https://github.com/voebb/wiblio-office/actions/workflows/discourse-plugin.yml).
- Die RSpec-Suite deckt Berechtigungen, Paket- und Requestsicherheit,
  WebDAV/OCS, Wiederholungen, Beitragskonflikte und Vorgangszustände ab.
  Die UI-Suiten prüfen beide Editoren, Auswahl und Abbruch, Fehler und
  Wiederholung sowie Fokus, Tastatur und Dialog-Geometrie im Foundation-Theme
  bei 1440×1000, 1024×900, 768×1024 und 320×800. Nextcloud wird in diesen
  automatisierten Läufen gestubbt.
- Am 23. November bestand der damalige Vollcheck nach Umstellung auf die
  nichtdestruktive Übernahme. Mit der nachfolgenden Kategorie-Beschränkung
  bestanden zunächst Backend, Systemtests und statische Checks; ein
  QUnit-Fall zum Vorlagenmenü einer Antwort war zu diesem Zeitpunkt offen.
- Am 27. November wurde dieser Fehler gezielt reproduziert. Nach
  Invalidierung des Composer-Menücaches bei geänderter Zugriffsfreigabe
  bestanden beide fokussierten QUnit-Fälle für die Kategorie-Beschränkung.
- Review-Branch: **294 Backend-, 39 Chromium-System- und 68 QUnit-Tests**,
  jeweils ohne Fehler. Lint, Typen, RuboCop, OpenSpec strikt (zehn Changes),
  Whitespace, Paketprüfung und Asset-Build bestanden. Der erste
  Wrapper-Lauf erreichte während Backend-RSpec sein Zeitlimit; die drei
  Laufzeitsuiten wurden danach vollständig separat ausgeführt.
- Details zur Szenarioabdeckung stehen in der [Abnahmematrix](acceptance-matrix.md).
  Die englische [technische Referenz](../review/technical-reference.md)
  beschreibt den Stand des veröffentlichten Branches.

## Gehostetes Wiblio Dev am 11. Dezember 2026

Geprüft mit Discourse-Core `74b316cb`, Nextcloud 34.0.7 und Collabora CODE
26.04.6.2. Die Browserprüfung lief mit zwei synthetischen Konten.

- Das Konten-MCP stellte die Anmeldelinks bereit. Das Forums-MCP
  `discourse_read_topic` bestätigte die Leserechte beider Konten. Der
  nur für Admins sichtbare Beitrag wurde dem normalen Testkonto verweigert.
- Im Wiblio-Composer wurde ein Word-Dokument vorbereitet, freigegeben und als
  Link gepostet. Collabora speicherte eine Textänderung. Der Textmarker wurde
  im anschließend über Nextcloud-WebDAV gelesenen DOCX bestätigt.
- Das Kategorienmodal öffnete über den Button neben „Neues Thema“.
  Die Ansicht mit Unterkategorien fasste einen Doppelverweis zusammen.
  Beide Beitragslinks standen in derselben Zeile. Die Ansicht ohne
  Unterkategorien zeigte nur den Hauptbeitrag. Das interne Dokument
  erschien nur beim Admin-Konto. Die Navigation zum Beitrag schloss das Modal.
- Im Dokumentenmodal verwendet „Name“ bei unbeschrifteten Links den
  Dateinamen aus der Nextcloud-Vorschau. Wiblio entfernt das technische
  UUID-Präfix. Wenn der Name weder über eine Linkbeschriftung noch über
  die Vorschau verfügbar ist, steht dort „Dateiname unbekannt“.
- Der Request-Test prüft zwei verschiedene Dateien im selben Beitrag.
  Auf dem aktiven Dev-Build zeigte der Browser über ein temporäres Konto
  die passenden Dateinamen mit und ohne Unterkategorien. Die Liste für
  Admins enthielt zusätzlich das geschützte Dokument mit seinem Dateinamen.
- Die Layoutprüfung mit Core `74b316cb` bestätigt das bis zu 800 Pixel
  breite Modal auf Desktop. Die Quellen stehen in einer abgesetzten
  Tabellenzeile über alle vier Spalten. Die Browserprüfung bei 1440,
  1024, 768 und 320 CSS-Pixeln bestätigte die Ausrichtung auf Desktop,
  die Kartenansicht auf Mobilgeräten und das Öffnen der verlinkten Beiträge.
- Die kompilierten Styles des aktiven Dev-Builds wurden mit drei
  Dokumenten im Browser geprüft. Im hellen und dunklen Design steht eine
  Trennlinie unter dem Tabellenkopf und zwischen den Dokumentgruppen.
  Die mobile Kartenansicht blieb bei 320 CSS-Pixeln ohne Überlauf.

## Live-Nachweise und Grenzen

Auf einer getrennten Testinstanz mit synthetischen Dokumenten wurden
WebDAV-/OCS-Smokes für die Formatgruppen, ein DOCX-Speichervorgang in
Collabora mit WebDAV-Rückleseprüfung, native Onebox-Karten und ein öffentlicher
Share-Download mit 303-Weiterleitung nachgewiesen. Ein vollständiger aktueller
Composer-/Import-Rundlauf gegen echte Dienste, browserseitige Passworteingabe,
reale Mobilgeräte, Assistenztechnologien und reale Proxy-/Log-Grenzen sind
damit nicht vollständig abgenommen. Der Quellenvergleich mit Discourse
2026.10.2 ersetzt keinen vollständigen Testlauf gegen diese Version.
