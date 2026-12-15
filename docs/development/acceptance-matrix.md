# Abnahmematrix gegen die vier Specs

Die nachfolgenden Tabellen dokumentieren die ursprünglichen Nachweise ab
2026-11-12. Der Review-Branch bestand zusätzlich **294 Backend-, 39 Chromium-
und 68 QUnit-Tests**, einschließlich des zuvor offenen Composer-Menüfalls
bei aktiver Kategorie-Beschränkung. Weitere Details: [Verifikation](verification.md).

Jede Zeile nennt das Szenario aus dem Change und den
Nachweis, der es lokal belegt. „Stub" bedeutet: Nextcloud antwortet über
gestubbte WebDAV-/OCS-Antworten (WebMock), kein echter Server.

## office-upload-destination (Change `choose-office-upload-destination`)

Nachweisstand: 245 Plugin-Specs, 31 Systemtests, 51 QUnit-Tests, Lint/Typen,
Rubocop, OpenSpec strikt, Whitespace (vollständiger `bash script/check` grün).

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Nativer Upload vor Zielwahl | `spec/system/office_document_spec.rb` (Anhang vorhanden, kein Busy-Zustand, dann Entscheidung); `test/javascripts/integration/office-upload-completion-test.gjs` (12 echte Editorfälle) | grün |
| Forum/Abbruch ohne Seiteneffekt | `test/javascripts/acceptance/office-destination-test.js` (Forum-Standard, Escape, Schließen), `office-native-choice-test.js` (Forum lässt Bytes unverändert) | grün |
| Nextcloud ersetzt nur die Zielreferenz | `office-native-choice-test.js` beide Editoren, sechs Formate; Integrationstests für Duplikate/gleiche IDs | grün |
| Transferfehler/unklarer Ausgang | `office-native-choice-test.js` (Fehler, Retry mit gleichem Key), Request-Specs (502/409/504) | grün (Stub) |
| Mehrere gleichnamige Dateien | `office-native-choice-test.js`, Modell-/Request-Specs für Promotion-Eindeutigkeit | grün |
| Entwurfswechsel/entfernte Referenz | `office-native-choice-test.js` (geänderter Entwurf, Referenz entfernt, Ergebnis bleibt über die Liste erreichbar) | grün |
| Fremde Upload-ID / fehlende Sitzung | `spec/requests/office_upload_transfers_spec.rb` (fremd, 404; anonym/API-Key/CSRF; secure Upload; Limits) | grün |
| Öffentlichkeitshinweis, Passwortschutz | QUnit/Systemtests (Hinweis sichtbar), Request-Spec (Passwort-Downgrade abgelehnt) | grün (Stub) |
| Private Kontexte | Systemtest nutzt sichtbaren Hinweis unabhängig vom Kontext; keine Rechteübernahme | grün (Hinweistext) |
| Keine Quelldateilöschung/-synchronisation | `office_upload_transfers_spec.rb` und `office_attachment_promotions_spec.rb` (`no DELETE`, Upload bleibt), README/Runbook | grün |
| Tastatur/Viewports | Systemtests: Fokus im Dialog, Geometrie 1440×1000, 1024×900, 768×1024, 320×800 für Zielwahl und Promotion; Erstellungsdialog zusätzlich Tab/Escape/Enter | grün (lokal) |

## office-attachment-promotion

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Autor/Admin/Moderator berechtigt | `spec/requests/office_attachment_promotions_spec.rb` (Autor, Admin, Moderator) | grün |
| Fremder Nutzer/Wiki-Editor, Editierfrist | dieselbe Datei (404 ohne Mutation) | grün |
| Mehrfachvorkommen/gleiche Datei | dieselbe Datei (nur gewählte Referenz ersetzt) | grün |
| Fremde Upload-/Referenz-ID | dieselbe Datei (404, kein Remote-Aufruf) | grün |
| Verifizierter Transfer vor Revision | dieselbe Datei (Datei/Share verifiziert, dann Revision), Storage-Specs | grün (Stub) |
| Geänderter Beitrag | dieselbe Datei (`post_changed`, keine Revision, Ergebnis bleibt, Retry ohne PUT) | grün |
| Reguläre Revision, eigener Absatz | dieselbe Datei (Editor, Änderungsgrund, Nachbartext, andere Vorkommen/Beiträge/Revisionen unverändert) | grün |
| Doppelaufruf/Replay nach Purge | Request-Spec (ein Ergebnis), Modell-Spec (`Operation.delete_all` danach lesbar) | grün |
| Native Beitragsaktion | `spec/system/office_promotion_spec.rb` (Aktion nur im „…“-Menü, nur bei Office-Anhang, Label „Edit together online“, Autor führt aus, Fremder sieht sie nicht, Fehler ohne Beitragsänderung); `plugin.rb`-Serializerflag | grün |
| Keine Löschung/Synchronisation | Request-/Systemtests (`no DELETE`, Upload bleibt), Runbook | grün |

## office-collaboration-toggle

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Vorlage ohne Discourse-Upload übernehmen | `spec/requests/office_collaboration_endings_spec.rb` (öffentlicher Download ohne Zugangsdaten, Inhaltsprüfung, neuer Upload, Ersetzung; keine Remote-Mutation) | grün (Stub) |
| Überführten Anhang übernehmen | dieselbe Datei (Link wird ersetzt, kein zweiter Download nach Erfolg) | grün (Stub) |
| Nur berechtigte Nutzer | dieselbe Datei (fremder Nutzer, fremder Digest, 404 ohne Download) | grün |
| Download-/Paket-/Upload-Fehler | dieselbe Datei (geschützte oder gesperrte Freigabe 422, ungültiges Paket 415, Beitrag bleibt) | grün |
| Beitrag geändert | dieselbe Datei (`post_changed`, keine Revision, Link bleibt, Retry ohne zweiten Download) | grün |
| Nextcloud bleibt unverändert | dieselbe Datei (`no DELETE`, keine OCS-Mutation, Systemtest prüft erhaltene Datei/Freigabe) | grün |
| Erneutes Aktivieren | Systemtest (Anhang danach wieder überführbar) | grün |
| Icon-only mit Tooltip | `spec/system/office_end_collaboration_spec.rb`, `office_promotion_spec.rb` | grün |
| Tastatur/Geometrie | `office_end_collaboration_spec.rb`/bestehende Dialogtests | grün (lokal) |

## office-composer: Onebox-Kartenbeschriftung (Change `label-office-onebox-cards`)

Nachweisstand: 275 Backend-, 35 System-, 63 QUnit-Tests, `bash script/check`
grün am 2026-11-12; Live-Prüfung mit einem dedizierten Testkonto und Testthema.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Keine Überschreibung | QUnit (leere Texte lassen Quelltext und Beschreibung stehen); live zeigen alle vier Karten die Nextcloud-Texte | grün |
| Überschriebene Texte | QUnit (Decorator setzt beide Texte, Linkziel bleibt); i18n-Override-Weg durch den bestehenden Site-Text-Systemtest belegt | grün (lokal) |
| Nur ein Text gesetzt | QUnit (einzeln gesetzte Texte ersetzen nur ihre Stelle) | grün |
| Leeren als Ausschalten | QUnit (`displayText` behandelt leer, leerzeichen-only und fehlend als „kein Override“); Live-Prüfung ohne Override | grün |
| Dateiname mit Präfix | QUnit (UUID-Regel); live `fcddb501-…-Testing.xlsx` → `Testing.xlsx`, `href` unverändert | grün |
| Dateiname ohne Präfix | QUnit (kein Treffer, keine Änderung) | grün |
| Nur ein Präfix | QUnit (kein Anzeigename übrig, unverändert) | grün |
| Fremde Onebox im selben Beitrag | QUnit (fremder Origin, fremder Pfad, andere Onebox-Klasse bleiben unangetastet); live keine fremde Karte im Thema | grün |
| Keine konfigurierte Base-URL | QUnit (keine Änderung) | grün |
| Wiederholtes Rendern | QUnit (zweiter Lauf ändert nichts, genau eine Markerklasse) | grün |
| Nicht angemeldeter Leser | Keine Live-Prüfung möglich (Instanz leitet anonym auf `/login`); Initializer ohne `currentUser`-Bedingung, Dekoration im Unit-Test direkt geprüft | teilweise belegt |
| Unerwartetes Markup | QUnit (fehlendes `p` bricht nicht, übrige Stellen werden gesetzt) | grün |

## Ältere Specs (Migrations-Change)

Weiterhin gültig für `office-composer`, `office-request-security`,
`office-storage-operations`, `office-plugin-lifecycle`; die Upload-Zielwahl
oben ersetzt fachlich den früheren automatischen Upload-Vertrag.

Stand der älteren Nachweise: 2026-11-07 mit damals 203 Plugin-Specs, 28
Systemtests, 16 QUnit-Tests.

Legende: **grün** = automatisierter Nachweis vorhanden, **manuell** = nur auf
einer echten Instanz prüfbar, **offen** = noch nicht geprüft.

## office-composer

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Neue Datei in beiden Editoren | `spec/system/office_document_spec.rb` (Markdown/Rich, Link + Originaltext) | grün |
| Alleinstehende URL ohne Markdown-Linklabel | Exakter QUnit-Einfügetext; Systemtests für Vorlagen/Uploads in beiden Editoren prüfen serialisiertes Markdown und angrenzenden Text | grün |
| Kanonische Share-Links als Dokumentziel | `shares_spec` (erzeugte URL), Request- und Systemtests für Vorlagen, Uploads und Passwort-Shares | grün (Stub) |
| Öffnen mit einmaliger Gastnamen-Bestätigung | am 2026-11-12 live: erster Link pro Browser bestätigt den vorausgefüllten Gastnamen, danach öffnet der Editor ohne Rückfrage; Direktlink ohne Rückfrage | grün (live) |
| Vorschau ausschließlich durch Discourse | am 2026-11-12 live: `allowlistedgeneric`-Karten mit Dateiname und Bild, kein Plugin-CSS, kein Überlauf | grün (live) |
| Überarbeiteter Erstellungsdialog | QUnit: drei Typen, feste Endung, korrekter Request, Retry; Systemtest: bündige volle Felder, Tastatur, Geometrie auf vier Viewports | grün (lokal) |
| Abbrechen oder Fehler | `test/javascripts/acceptance/office-document-test.js` (cancel, Fehler/Retry), Systemtest deutscher Fehlerfluss | grün |
| Erfolgreiche Übertragung | QUnit (sechs Formate, Multipart), Systemtest ODS-Upload in beiden Editoren | grün (Stub) |
| Download/Übertragung fehlgeschlagen | QUnit (Fehler ohne Link, Key-Wiederverwendung) | grün |
| Entwurfswechsel während einer Anfrage | QUnit (kein Einfügen in fremden Entwurf, `lastResult`) | grün |
| Zwei Dateien mit gleichem Namen | Request-Spec (zwei Pfade, zwei Shares), QUnit (stabiler Key je Datei) | grün (Stub) |
| Dialog per Tastatur | Systemtest: Fokus im Namensfeld, Tab zum Passwort, Escape, Enter sendet | grün |
| Deutsche Oberfläche | Systemtest mit `locale=de`: Titel, Labels, Hinweis, Fehlermeldung | grün |

## office-request-security

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Gefälschter Origin und alter Browser-Key | `spec/requests/operations_controller_spec.rb` (anonym, Origin ohne Token → 403) | grün |
| Fehlender CSRF-Nachweis | dieselbe Datei (`csrf_failed`, echtes `allow_forgery_protection`) | grün |
| API-Key statt Sitzung | `session_required` vor jeder Action | grün |
| Nextcloud mit sensiblen Fehlerdaten | `secret_handling_spec.rb`, `secret_hygiene_spec.rb`, Client-Spec (keine Rohantworten) | grün |
| Fremdes Operationsergebnis | Request-Spec (IDOR → 404, `no-store`) | grün |
| ZIP als docx getarnt | `package_validator_spec.rb`, Request-Spec (415, kein Remote-Call) | grün |
| Gefährliche Paketstruktur | Traversal, Symlink, Duplikate, DTD/Entities, defektes XML | grün |
| Größe/Archivbudget | Limits- und Validator-Specs (413, Budgets) | grün |
| Anfragelimit | Rate-Limit-Specs (429, Retry-After, Slots) | grün |
| Manipulierte URL oder Redirect | `nextcloud_client_spec.rb` (keine Redirects, `downloadUrl` abgelehnt, private IPs) | grün |
| Share-Passwort nicht in Logs/Antworten | Canary-Specs, Parameterfilter | grün (nur Rails-Logs) |

## office-storage-operations

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Kollision oder konkurrierender Upload | `webdav_spec.rb` (If-None-Match, 412, parallele PUTs), Request-Spec gleiche Namen | grün (Stub) |
| Doppelklick oder verlorene Antwort | Request-Spec Replay ohne Mutation, QUnit Doppel-Submit | grün (Stub) |
| Veränderte Nutzlast | Fingerprint-Konflikt → 409 | grün |
| Share-Erstellung erfolgreich | `shares_spec.rb` (JSON, Typ 3, Rechte 3, URL-Prüfung) | grün (Stub) |
| Passwortpolicy nicht erfüllt | Share-Spec (Policy-Fehler, kein Downgrade) | grün (Stub) |
| Share existiert trotz verlorener Antwort | Request-Spec Wiederfindung statt Neuanlage | grün (Stub) |
| Bereinigung nicht möglich | keine automatische Löschung; `purge_completed!` nur lokal | grün |
| Lokale Aufbewahrungsfrist | Modell-Spec (`purge_completed!`, 7 Tage, 500 pro Lauf) | grün |
| Discourse-Mitgliedschaft endet | keine Rechteableitung; Link bleibt öffentlich | Design, nicht testbar |

## office-plugin-lifecycle

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Plugin deaktiviert/nicht konfiguriert | `plugin_boot_spec.rb`, `configuration_spec.rb` (503 `not_configured`) | grün |
| Qualitätsprüfung | `bash script/check` (Lint, Typen, Rubocop, OpenSpec, Specs, QUnit) | grün |
| Produktiver Zielstand weicht ab | [operations.md](operations.md) Kompatibilitätsliste | offen (echte Instanz) |
| Erfolgreicher Umstieg | [operations.md](operations.md) Cutover | offen (echte Instanz) |
| Rücknahme der Aktivierung | [operations.md](operations.md) Rollback; Boot-Spec (Deaktivierung löscht nichts) | teilweise grün |

## Echte Testinstanz

Stand: 2026-11-06. Discourse 2026.10.0, Nextcloud 35.0.2, Nextcloud Office
12.0.1, Collabora CODE 26.04.5.2. Nur synthetische Dateien im Ordner
des Testkontos; keine Nutzerdateien. Nachweise sind lokale, nicht
versionierte Probes.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Backend-Smoke DOCX/XLSX/PPTX inkl. Replay | `office-poc-smoke.rb` (drei Vorgänge `completed`, identische Wiederholung) | grün |
| Share-Rechte unverändert 3 | OCS-Prüfung im Adapter; nach Abschalten der Föderation öffentlicher Links keine Aufweitung | grün |
| Editor öffnen, bearbeiten, speichern | `collabora-poc.cjs` mit `OFFICE_POC_EDIT=1` (Document_Loaded, `Action_Save_Resp` true, Änderung per WebDAV sichtbar) | grün (DOCX) |
| Editor DOCX Persistenz | Nach dem Speichern per WebDAV geladen; Textmarker `PoC-save-format-0-20261106` in `word/document.xml` enthalten | grün |
| Editor XLSX/PPTX öffnen | `collabora-poc.cjs` (HTTP 200, Container sichtbar, `mapLoaded` true) | grün |
| Editor XLSX/PPTX automatisiert bearbeiten/speichern | Selektor `.leaflet-cursor` ist textdokument-spezifisch; nach drei Fehlversuchen gestoppt | offen (Nutzerabnahme) |
| Direkter Office-Link ohne Passwort | `probe-office-isolation.py` (HTTP 200, nur Zieldatei) | grün |
| Passwortgeschützter Direktlink | `probe-office-password.py` (frische anonyme Sitzung: HTTP 500, kein Passwortfeld) | blockiert, Fallback akzeptiert |
| Passwortgeschützter kanonischer Link | `probe-office-password.py` (HTTP 303 → `/authenticate/`) | grün |
| Einzeldatei-Isolation | `probe-office-isolation.py`: zwei Geschwisterdateien; kein Leak über Pfadmanipulation, Token-Tausch (404) oder öffentliches DAV (401) | grün |
| Sechs Uploadformate (Backend) | `office-poc-six-formats.rb`: DOCX/XLSX/PPTX/ODT/ODS/ODP je Direktlink, Replay identisch, Dateien byte-identisch per WebDAV | grün |

## Wiblio Dev am 12. Dezember 2026

Geprüfter Build `20261212T192513172774Z-159270394da8`. Ein reguläres
synthetisches Testkonto arbeitete im Chromium-Browser in einer privaten
Kategorie. Nextcloud und Collabora liefen auf der Testinstanz.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| DOCX im Rich-Text-Composer erstellen und teilen | Privater Entwurf in Nextcloud; veröffentlichter Beitrag enthält Freigabelink und ursprünglichen Begleittext | grün |
| Freigabelink ohne Passwort öffnen | Aus dem Forumsbeitrag über Gastdialog in den Collabora-Editor | grün |
| DOCX-Freigabe mit Passwort | Falsches Passwort hielt den Browser am Passwortformular. Das richtige Passwort öffnete Collabora bei 1440 px per Tastatur und bei 320 px in Mobil-Emulation. Anonymer Direktdownload blieb gesperrt. | grün |
| Aktive Nextcloud-Passwortrichtlinie und Freigaberechte | Der Live-Policy-Endpunkt lehnte das schwache Passwort ab und akzeptierte das starke. OCS bestätigte Passwortschutz und Freigaberechte für die erwarteten Einzeldateien. | grün |
| Text im Gasteditor ändern und speichern | Gast-Rundgang geschlossen, Prüftext eingegeben und gespeichert. Collabora bestätigte das Speichern. Der Prüftext stand in `word/document.xml` der per WebDAV geladenen Datei. | grün |
| XLSX und PPTX im Gasteditor bearbeiten | Nach Schließen des Rundgangs eine Tabellenzelle und ein Textfeld auf einer Folie bearbeitet. Collabora bestätigte beide Speicherungen. Die Prüftexte standen in den jeweiligen Dateistrukturen der per WebDAV geladenen Dateien. | grün |
| Bearbeitete DOCX als Forumsanhang importieren | Beitragsaktion ersetzte den Freigabelink durch den Anhang. Browserdownload und WebDAV-Datei hatten denselben SHA-256-Wert. Der Prüftext war im Anhang enthalten. Begleittext und Nextcloud-Freigabe blieben erhalten. | grün |
| Vorhandene DOCX aus dem Composer nach Nextcloud kopieren | Zwei synthetische DOCX im selben Beitrag. Der erste Upload blieb als Forumsanhang erhalten. Für den zweiten ersetzte der Composer nur den gewählten Anhang durch den Freigabelink. WebDAV-Kopie und Freigabe-Download entsprachen dem Original bytegenau. Der Begleittext blieb erhalten. | grün |
| Vorhandene XLSX und PPTX nach Nextcloud kopieren | Zwei synthetische Dateien im selben Beitrag. Der Composer setzte je Datei einen eigenen Freigabelink und erhielt den Begleittext. Original, WebDAV-Kopie und Freigabe-Download hatten je Datei denselben SHA-256-Wert. | grün |
| Vorhandene ODT, ODS und ODP nach Nextcloud kopieren | Nach Erweiterung von `authorized_extensions` auf Wiblio Dev für alle drei Dateien je einen Freigabelink veröffentlicht. Original, WebDAV-Kopie und Freigabe-Download stimmten je Datei bytegenau überein. | grün |
| Dialoge bei 1440 und 320 CSS-Pixeln | Axe-core 4.10.3 meldete nach Ende der Einblendung in Erstellen, Upload-Zielwahl, Import und Passwortformular keine Verstöße der ausgewählten WCAG-2.2-AA-Regeln. Tastaturfokus blieb im Erstellungsdialog. | grün (automatisierte Teilprüfung) |
| Echtes Handy mit TalkBack | Xiaomi über USB, Android 14 und Chrome 158 bei 392 CSS-Pixeln. Einmalige Dev-Einladung im separaten Browserkontext eingelöst, privates Testthema geöffnet. Der Freigabelink ließ sich mit aktivem TalkBack per Android-Tastatureingabe öffnen. Android meldete dabei aktive Sprachausgabe. Chrome meldete die Rollen und Namen „Passwort“ und „Übermitteln“. Nach Passworteingabe und Gastnamen-Bestätigung lud der Collabora-Editor. | grün (Zugangsablauf) |
| Dev-Reverse-Proxy | Beide Zertifikate geprüft, HTTP/2 erreicht. 10 MiB per HTTPS/WebDAV durch den Nextcloud-Proxy hoch- und bytegleich zurückgeladen. Caddy lässt dem Dev-Backend 105 s für Antwortheader, der Office-Vorgang hat ein Budget von 90 s. | grün |
| Freigaben in Dev-Protokollen | Caddy- und Logster-Stichprobe ohne Prüfpasswort und Freigabetokens. Nextcloud-Apache protokolliert nach der Formatkorrektur Methode, Status, Bytezahl und Dauer ohne Ziel-URL und Referrer. Rails filtert die Freigabe in Vorschau- und Beitragsanfragen. Beide Korrekturen anhand neuer Live-Anfragen geprüft. | grün für neue Anfragen |

Der Gast-Rundgang kann den Tastaturfokus nach dem Start des Editors übernehmen.
Im ersten Lauf bestätigte Collabora das Speichern, obwohl die Eingabe den Editor
noch nicht erreicht hatte. Der Folgelauf wartete auf den Rundgang, schloss ihn
und prüfte erst danach die Eingabe und den Dateiinhalt.

Vor der Einstellungskorrektur wies der Composer ODT, ODS und ODP mit dem
Hinweis auf erlaubte Dateitypen ab. Dabei entstanden keine Uploads oder
Nextcloud-Vorgänge. Die Dev-Freigabeliste enthält jetzt DOCX, XLSX, PPTX, ODT,
ODS und ODP zusätzlich zu den bisherigen übrigen Dateitypen.

Die Log-Nachprüfung lief auf Wiblio Dev
`20261212T201652254205Z-159270394da8`. Der Build bestand 154 Wiblio-Specs
sowie die Prüfung von Anmeldung, Sitzung und Assets. Der isolierte
Office-Lauf bestand 302 Backend-Specs, darunter den neuen Log-Regressionstest.
Ältere Logeinträge können Freigabetokens aus der Zeit vor der Korrektur enthalten.

## Team-Rollout am 12. Dezember 2026

Der geprüfte Team-Build war `core-788b2756cd8c8f704989d42719e5a7892d6f953904f8919a937860e9fcfa0946`.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Team-Archiv mit Office | Der Export enthält den gepinnten Office-Git-Baum, seine Migrationen und gebauten Assets. 29 Tests für Team-Export und Release-Verwaltung bestanden. | grün |
| Aktivierung und Wiederherstellung | In einem eigenen Docker-Projekt startete das bisherige Team-Image mit frischer Datenbank. Die Probe prüfte 30 Migrationen auf einer Kopie, die Wiederherstellung nach simuliertem Fehler und den Schutz vor einem manuellen Rückwechsel auf ein inkompatibles Schema. | grün |
| Office im Team-Testimage | Die Testsitzung blieb gültig. Eine DOCX wurde über den Team-Container erstellt und anschließend bytegenau über die Nextcloud-Freigabe heruntergeladen. Die Probe nutzte einen eigenen synthetischen Nextcloud-Zugang über WireGuard. | grün |
| Team-Freigabe und Liveprüfung | Dasselbe geprüfte Docker-Image aktiviert. Bestehende Team-Datenbank kopiert und migriert. HTTPS, anonymer Zugangsschutz, Anmeldung mit Testeinladung sowie Wiblio- und Office-JavaScript live geprüft. | grün |

## Stand der Nachweise

- Beim Rollout am 12. Dezember war der Office-Anschluss auf Team deaktiviert.
  Der Test mit einer DOCX lief in der isolierten Testinstanz.
- Der [Office-Workflow](../../.github/workflows/discourse-plugin.yml) reagiert auf
  Pushes nach `main` und auf Pull Requests. Die Ergebnisse stehen in den
  [GitHub-Actions-Läufen von Wiblio Office](https://github.com/voebb/wiblio-office/actions/workflows/discourse-plugin.yml).

## Zurückgestellt

- Bearbeitung innerhalb des Collabora-Editors mit Screenreader. Diese Prüfung
  ist für dieses Review zurückgestellt. Der physische Android-Test belegt
  Anmeldung und Zugang bis zum Editor.
