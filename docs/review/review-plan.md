# Review-Plan für Discourse Nextcloud Office

## Prüfstand

- Branch `feat/nextcloud-office-extensions` auf `64e1522`. Den Erweiterungsdiff gegen den MVP-Stand `677cba2` lesen. Beim Vergleich mit `origin/main` auf `2ac19e8` zusätzlich Plugin-Installation, Ablösung des Theme-/PHP-Pfads und verbleibende Altlasten prüfen.
- Discourse `2026.10.0` auf `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` ist der primäre Prüfstand. Den dokumentierten Quellenvergleich für `2026.10.2` bei Aussagen zu dieser Version berücksichtigen und bei Bedarf durch einen gezielten Lauf ergänzen. [Kompatibilitätsnotizen](../development/discourse-2026-10-compatibility.md)
- Den [Functional Guide](functional-guide.md) als Soll für sichtbares Verhalten und die [Technical Reference](technical-reference.md) als Wegweiser zu Implementierung und Nachweisen verwenden. Bei Abweichungen die einschlägigen OpenSpec-Änderungen und ADRs hinzuziehen. Für den Import gilt die nichtdestruktive Semantik aus [ADR 0008](../adr/0008-non-destructive-office-import.md). ToDo Inbox liegt außerhalb des Office-Reviews.

## 1. Berechtigungen und Zugriff auf Dateien

- Die Routen vom Controller bis zum Schreibvorgang verfolgen. Prüfen, ob Sitzung, CSRF, Plugin-Konfiguration, native Discourse-Berechtigungen und `CloudActionPolicy` auf den relevanten Endpunkten greifen. Sichtbarkeit von Menüeinträgen und serverseitige Freigabe je Aktion abgleichen. [Routen](../../config/routes.rb) · [Controller](../../app/controllers/discourse_nextcloud_office/)
- Die Rollenmatrix bei ein- und ausgeschalteter Kategorie-Beschränkung prüfen. Dazu gehören Admin, zuständige und unzuständige Kategorie-Moderation, globale Moderation, Beitragsautor und reguläres Mitglied. Kontextfälle sind ein unpublizierter Entwurf, eine Antwort, eine Bearbeitung, eine eingeschränkte Kategorie, eine persönliche Nachricht und ein Shared Draft. Bei Änderungen der Kategorie oder Berechtigung während einer Operation den erneuten serverseitigen Check prüfen. [Rollen im Functional Guide](functional-guide.md#7-roles-and-permissions)
- Die Bindung von Uploads und Vorgängen an Benutzer, Ziel und Referenz anhand des Codes und bestehender Request-Specs prüfen. Lokale und geschützte Uploads sowie Core-Deduplizierung einbeziehen. Nachvollziehen, wo App-Passwort, Share-Passwort und zugriffsgewährende URLs in API-Antworten, Persistenz und Diagnose auftauchen dürfen. [Technische Referenz zu Endpunkten](technical-reference.md#4-endpoints-configuration-and-authorization)
- An der Nextcloud-Grenze die dokumentierten Invarianten für TLS, Zielhost, öffentliche Downloads und Weiterleitungen prüfen. Bestehende Specs zur Dateistruktur, zu Größen- und Zeitbudgets sowie zur bestätigten Share-Berechtigung den entsprechenden Codepfaden zuordnen. In privaten Discourse-Kontexten muss die Oberfläche das separate Zugriffsmodell editierbarer öffentlicher Links verständlich machen. [Technische Referenz zum Transport](technical-reference.md#5-validation-nextcloud-transport-and-persistence)

## 2. Wiederholung, Dateikopien und Beitragsrevisionen

- Den Ablauf im `OperationRunner` von der Journalanlage bis zur verifizierten Freigabe verfolgen. Für Zeitüberschreitungen rund um WebDAV-PUT und OCS-Share-Erstellung prüfen, was bei Wiederholung mit denselben Eingaben passiert. Gleichzeitige Anfragen, geänderte Eingaben und eine bereits bestätigte Dateikopie in die Prüfung einbeziehen.
- Bei veröffentlichten Beiträgen mit mehrfach referenziertem Anhang prüfen, ob die ausgewählte Referenz ersetzt wird. Beim Import eines identischen Links an mehreren Stellen die dokumentierte Auswahl des ersten Vorkommens prüfen. In beiden Richtungen müssen übriger Inhalt und ältere Revisionen erhalten bleiben. Bei veraltetem Post-Stand muss die neuere Revision erhalten bleiben. Bei Wiederholung prüfen, wann ein verifiziertes Zwischenergebnis wiederverwendet werden kann.
- Den Import einer öffentlich herunterladbaren Office-Version bis zum gespeicherten Discourse-Anhang verfolgen. Für Freigaben mit Passwort oder Login eine verständliche Fehlermeldung und den Erhalt des Beitrags prüfen. Auf Nextcloud müssen Datei und Freigaben nach einem Import weiter bestehen. [Abnahmematrix](../development/acceptance-matrix.md) · [ADR zum Import](../adr/0008-non-destructive-office-import.md)

## 3. Composer, Beitragsmenü und Onebox

- In Markdown und Rich Text die drei Vorlagenformate und die Zielwahl nach einem nativen Upload prüfen. „Im Forum behalten“ muss den Anhang ohne Cloud-Transfer belassen. Bei bestätigter Übertragung muss genau die gewählte Referenz weichen. Gleichnamige Uploads, mehrere wartende Entscheidungen, Abbruch, Entwurfswechsel und Wiederholung über den Uploadverlauf abdecken. Für die eingeschränkte Antwort den bereits dokumentierten Regressionstest zur Aktualisierung des Composer-Menüs priorisieren.
- Die früheren Review-Punkte direkt an den heutigen Stellen im Code und Browser prüfen. Dazu gehören native Glimmer-/FormKit-Dialoge, die Übernahme der eingegebenen Werte, verständliche Zustände bei Fehler und Erfolg sowie Fokus und Tastaturbedienung. Im Foundation-Theme die rechte Dialogkante und sichtbare Aktionen auf schmalem und breitem Viewport messen. Englische und deutsche Texte sowie benutzerdefinierte Site-Texte für Onebox prüfen.
- Für Onebox eine passende Office-Karte, einen passenden Link ohne verfügbare Vorschau und eine fremde Karte vergleichen. Die Beschriftung darf weder die eigentliche Linkadresse noch den Beitragstext verändern. [Composer- und Browserabläufe](technical-reference.md#3-browser-integration-and-post-revision-flows)

## 4. Installation und Wiederholbarkeit

- Plugin-Boot, Settings und die fünf Migrationen gegen den gepinnten Core prüfen. Die Neuanlage und das Upgrade vom MVP mit bestehenden Plugin-Daten als getrennte Szenarien behandeln. Deaktivierung und anschließende Nutzung bestehender Beiträge und Freigaben prüfen.
- Runtime-Archiv, Asset-Build, Lizenzen und den Wechsel vom bisherigen Theme-/PHP-Pfad prüfen. Den in der Technical Reference dokumentierten Rake-Task mit entfernter Implementierung als konkreten Prüfpunkt für Paket und Betriebsdokumentation aufnehmen. [Build und Installation](technical-reference.md#6-build-installation-maintenance-and-licensing)
- Beim eigentlichen Review die projektspezifische Skill-Anleitung verwenden. Für die betroffenen Pfade gelten die Skills zu Frontend-Konventionen, HTML/CSS, Settings, Migrationen und Testcode. [Skill-Anleitung](../development/discourse-skills.md)

## Ausführung und Nachweise

1. Mit Quellreview und Abgleich der vorhandenen Tests beginnen. Dann `bash script/check --fast` für statische Checks und Paketprüfung ausführen. Für Laufzeitprüfungen den dokumentierten isolierten Core-Harness verwenden und Asset-Build, Backend-RSpec, Chromium-Systemspecs und QUnit bei Bedarf einzeln laufen lassen. Der gepinnte Core-Commit ist im übergeordneten Checkout verfügbar. Die lokale Plugin-Testumgebung `.local` fehlt und der dokumentierte Aufbau verwendet Homebrew-Pfade. Die Laufzeitumgebung für den gepinnten Stand vor dem ersten Lauf verifizieren. [Lokaler Testaufbau](../development/local-tests.md)
2. Die dokumentierten **294 Backend-, 39 Chromium- und 68 QUnit-Tests** als vorhandenen Nachweis am gepinnten Core referenzieren. Für jeden neuen Lauf Commit, Umgebung und Ergebnis erfassen. Hosted CI anhand eines tatsächlich ausgeführten Runs bewerten, sobald einer vorliegt. [Verifikationshistorie](../development/verification.md)
3. Für die Integrationsabnahme auf einer freigegebenen isolierten Instanz mit synthetischen Dateien mindestens einen vollständigen Rundlauf durchführen. Einen DOCX-Anhang aus dem Composer nach Nextcloud kopieren, in Collabora bearbeiten und speichern, die bearbeitete Version in Discourse importieren und den Inhalt sowie den Fortbestand der Freigabe prüfen. Eine geschützte Freigabe separat im Browser öffnen und das erwartete Verhalten beim Import prüfen. Onebox, reale Mobilgeräte, Assistenztechnik und Betriebsproxies als eigene Prüfpunkte mit tatsächlich erzieltem Nachweis erfassen. [Betriebsrunbook](../development/operations.md)

## Reviewergebnis

Findings nach Schwere priorisieren und jeweils Code-Stelle, betroffenes Szenario, erwartetes und beobachtetes Verhalten sowie Nachweis festhalten. Berechtigungsverletzungen, Verlust von Daten oder Beitragsinhalt und fehlgeschlagene Installation am Ziel-Core haben Vorrang. Offene Nachweise als solche ausweisen und bei der Empfehlung für die Abnahme berücksichtigen.

### Stand auf `fix/nextcloud-office-review-findings`

Die Fixes für Quellberechtigungen (`19981c0`), angrenzenden Beitragstext
(`051f03d`), doppelte Kopien (`e5b7c57`) und den Passwortschutz gespeicherter
Freigaben (`a58a622`) sind umgesetzt. Bei neuen Composer-Vorgängen erlaubt
die Vorabprüfung eine Passwortkorrektur vor der Dateierstellung (`83c9401`,
`cff43a4`).
Für die Fehlerdiagnose verknüpft das Serverlog die Office-Korrelations-ID
mit der Aktion, dem internen Fehlercode und bei vorhandener Zuordnung der
numerischen Vorgangs-ID (`b7de06f`). 100 Request-Specs bestanden lokal,
einschließlich der Prüfung auf sensible Daten in der Diagnosemeldung.

1. **Rückimport aus einem Beitrag (`b664df4`).** Discourse rendert das Markdown
   während der Prüfung mit eindeutigen URL-Markierungen. So lässt sich der
   anklickbare Link auch dann seiner Quellstelle zuordnen, wenn dieselbe URL
   im Codebeispiel vorkommt. Die Request-Tests prüfen die Auswahl, die
   Platzierung des Anhangs und den Erhalt benachbarter Satzzeichen.
   `PrettyText.markdown` ist im Ziel-Core `05445c3bf99` belegt. Der lokale
   Lauf am 4. Dezember 2026 auf Core `e562694f3bb` hat 50 Tests bestanden.
2. **Ersetzung im Rich-Text-Editor (`8a77a07`).** Das Plugin prüft den Entwurf
   nach dem Editor-Ereignis. Bleibt der Anhang stehen, zeigt der offene
   Dialog den Link zur fertigen Kopie. Eine manuelle Nutzungsprobe hat
   die erfolgreiche Ersetzung bestätigt. Der QUnit-Test reproduziert
   die abweichende Serialisierung eines Dateinamens mit führendem
   Unterstrich mit dem echten Rich-Text-Editor. Am 4. Dezember 2026 sind
   im lokalen Core `e562694f3bb` alle 70 Plugin-QUnit-Tests durchgelaufen.
   Die 13 Editor-Tests bestanden auch am abschließenden Stand. Im lokalen
   Checkout lautet das QUnit-Ziel `--target discourse-nextcloud-word`,
   entsprechend dem Verzeichnisnamen. [Regressionstest](../../test/javascripts/integration/office-upload-completion-test.gjs#L102)
3. **Erstinstallation bei VOEBB.** Das Plugin wird auf der Produktivinstanz
   erstmals genutzt. Die Abnahme prüft die Einrichtung der Plugin-Tabellen
   mit leerem Vorgangsjournal und den vollständigen Office-Rundlauf mit
   der vorgesehenen Nextcloud. Für den Produktivstart gibt es keine
   bestehenden Plugin-Vorgänge, Dateien oder Freigabelinks zur Übernahme.
   Die dauerhafte Bindung des Journals an das Nextcloud-Ziel bleibt
   ein möglicher Folgechange für einen späteren Instanzwechsel im Betrieb.

Die Bereinigung nach bestätigtem Abbruch ist als eigener Folgechange
vorgesehen. Die GitHub-CI-Abnahme und der `d-compat`-Nachweis folgen am
VOEBB-Zielstand.

### Lokale Installationsprobe am 6. Dezember 2026

- Das geprüfte Plugin-Paket von `b7de06f` wurde in einem separaten
  Checkout von Discourse `2026.10.0` (`05445c3bf99`) mit eigener
  Datenbank und eigenem Redis-Namensraum installiert. Alle fünf
  Plugin-Migrationen liefen durch. Die Tabellen für Vorgänge,
  Anhangsübernahmen und Rückimporte waren danach leer. Die gleiche
  Schema-Prüfung bestand auf dem lokalen Core `e562694f3bb`.
- Auf beiden Core-Ständen bestand der vollständige Browser-Rundlauf.
  Der Composer erstellte eine öffentliche DOCX-Freigabe, deren Lese- und
  Bearbeitungsrechte das Plugin über die OCS-Antwort prüfte. Nach der
  Veröffentlichung wurde das Dokument in Collabora bearbeitet und als
  Discourse-Anhang zurückimportiert. Die Änderung war in beiden DOCX-Dateien
  nachweisbar. Der Beitragstext blieb erhalten und die ursprüngliche
  Nextcloud-Freigabe blieb erreichbar. Der Testbeitrag auf `2026.10.0`
  hat die Topic-ID 9.
- Auf beiden Core-Ständen wies Nextcloud ein häufig verwendetes
  zehnstelliges Passwort mit HTTP 422 und `share_password_rejected`
  zurück. Mit einem korrigierten Passwort erstellte derselbe Composer-
  Dialog die Freigabe. Nextcloud fragte das Passwort ab und öffnete
  das Dokument nach der Eingabe in Collabora.
- Die Probe verwendete synthetische Dokumente und die lokale Nextcloud
  `35.0.2` mit integriertem Collabora CODE. Die Abnahme mit der
  vorgesehenen Nextcloud bei VOEBB sowie die Nachweise für `d-compat`
  und GitHub CI folgen beim Umzug.

### Passwortablehnung blockiert die Korrektur im Composer

**Schweregrad mittel.** Der Befund wurde am 4. Dezember 2026 mit Plugin
`64e1522` auf Discourse-Core `e562694f3bb` und Nextcloud `35.0.2` beobachtet.

1. Im Composer ein Word-Dokument aus einer Vorlage mit einem Passwort
   anlegen, das Nextcloud ablehnt, etwa einem zu kurzen Passwort oder einer
   häufig verwendeten zehnstelligen Ziffernfolge. Der Composer meldet
   HTTP 502 mit `operation_unknown` und fordert zur unveränderten
   Wiederholung auf.
2. Ein zulässiges Passwort eingeben und erneut absenden. Sowohl beim
   ursprünglichen als auch bei einem geänderten Dateinamen folgt HTTP 409
   mit `operation_conflict`. Schließen und erneutes Öffnen desselben
   Vorlagendialogs kann die gespeicherte Vorgangs-ID wiederverwenden.

Der Fehler wurde im Composer beobachtet und mit synthetischen Eingaben über
den Vorlagenpfad im `OperationRunner` reproduziert. Nextcloud meldete für
die Passwortablehnung OCS HTTP 400. Ein starkes Passwort und eine zufällig
erzeugte zehnstellige Ziffernfolge wurden akzeptiert. Mit einer frischen
Vorgangs-ID war die Erstellung unter dem ursprünglichen Namen erfolgreich.
Die Datei des abgelehnten Vorgangs lag zu diesem Zeitpunkt bereits in
Nextcloud. Das lokale Journal stand auf `file_created`.

Der `OperationRunner` gibt die bestätigte Ablehnung als unbestätigten
Ausgang zurück. Der Composer behält die Vorgangs-ID, und das Modell lehnt
geänderte Eingaben für diese ID ab. [Fehlerbehandlung im
Runner](../../lib/discourse_nextcloud_office/operation_runner.rb#L47-L52) ·
[Wiederaufnahme im Composer](../../assets/javascripts/discourse/api-initializers/nextcloud-office.js#L40-L55) ·
[Bindung an Eingaben](../../app/models/discourse_nextcloud_office/operation.rb#L14-L38)

Erwartet ist eine verständliche Meldung über die bestätigte Ablehnung und
eine Möglichkeit, das Passwort für die bereits erstellte Datei zu
korrigieren. Bei einem unklaren Ausgang muss der bestehende Vorgang weiterhin
mit denselben Eingaben wiederaufnehmbar sein.

### Code-Review des Erweiterungsdiffs

Geprüft wurde `677cba2...64e1522` mit Schwerpunkt auf Berechtigungen,
Freigaben, Wiederholung, Beitragsrevisionen und Editorzuständen. Die
serverseitigen Berechtigungsprüfungen, die Validierung eingehender Dateien
und der nichtdestruktive Import sind tragfähige Grundlagen. Vor der Abnahme
haben die Speicherung von Freigaben und der Abgleich zwischen Beiträgen und
Vorgangsjournal Vorrang.

#### Hoch · Wiederverwendung einer Freigabe übergeht die Passwortwahl

Beim Übertragen eines veröffentlichten Anhangs kann ein bereits verifiziertes
Ergebnis aus dem Vorgangsjournal wiederverwendet werden. In diesem Zweig
wird der gespeicherte Freigabelink direkt in den Beitrag geschrieben. Der
Passwortwunsch der aktuellen Anfrage wird dabei übersprungen. Eine vorhandene
Freigabe ohne Share-Passwort kann so übernommen werden,
obwohl der Dialog Passwortschutz verspricht. Die Entscheidung zur
Wiederverwendung muss den angeforderten Schutz berücksichtigen. Aus dem
Quellcode belegt. Der vorhandene Wiederholungstest deckt die Wiederverwendung
mit gleichbleibendem Schutz ab. [Wiederverwendung im
Service](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L88-L105) ·
[Vorhandener Request-Spec](../../spec/requests/office_attachment_promotions_spec.rb#L246)

#### Mittel · Bei parallelen Übertragungen kann der gespeicherte Stand zurückfallen

Die Übertragung liest oder verändert den Zuordnungsdatensatz vor der
Redis-Sperre. Innerhalb der Sperre arbeitet sie mit demselben Ruby-Objekt
weiter. Eine wartende Anfrage kann deshalb einen veralteten Zustand
verarbeiten, eine weitere Cloud-Kopie anlegen oder einen bereits angewendeten
Vorgang als `remote_verified` speichern. Beitragsrevision und
`mark_applied!` werden außerdem getrennt gespeichert. Die
Post-Revisionsprüfung schützt den Beitragstext vor einer konkurrierenden
Änderung, deckt diese Auseinanderentwicklung des Journals aber nicht ab.
Der parallele Lauf gegen die lokale Nextcloud hat den Befund bestätigt.
[Lokale Nachprüfung](#lokale-nachprüfung-auf-64e1522) ·
[Sperrgrenze](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L19-L54) ·
[Status nach der Beitragsrevision](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L119-L141)

#### Mittel · Import erkennt sichtbare Links und Codebeispiele unterschiedlich

Eine Parserprobe mit synthetischen Beiträgen ergab einen Kandidaten für die
alleinstehende URL, keinen Kandidaten für dieselbe URL mit anschließendem
Satzpunkt und einen Kandidaten für die URL in einem Codeblock. Der Scanner
arbeitet auf dem rohen Markdown. Bei einem Import aus einem Codeblock kann
die Anhangssyntax dadurch innerhalb des Codeblocks landen. Geprüft wurde
die Erkennung. Die Ersetzung im Codeblock wurde aus der anschließenden
String-Ersetzung abgeleitet. [URL-Erkennung](../../lib/discourse_nextcloud_office/office_url.rb#L16-L27) ·
[Ersetzung im Beitrag](../../lib/discourse_nextcloud_office/collaboration_end_service.rb#L114-L138)

#### Mittel · Die Upload-Auswahl kann eine nicht erfolgte Ersetzung als Erfolg behandeln

Die Referenzprüfung im Composer ist konservativ, danach löst das Plugin
jedoch ein Editor-Ereignis aus und meldet nach einem Tick Erfolg, ohne den
neuen Entwurf zu prüfen. Core kann die Rich-Text-Ersetzung abbrechen, etwa
wenn die separate Markdown-Serialisierung keine passende Stelle findet.
Dann kann der Dialog schließen, obwohl der Entwurf weiter den Anhang
enthält. Aus dem Code abgeleitet. Ein Browserfall mit genau diesem Abbruch
steht aus. [Ersetzung im
Plugin](../../assets/javascripts/discourse/lib/office-upload-reference.js#L88-L106) ·
[Schließen des Dialogs](../../assets/javascripts/discourse/components/modal/nextcloud-office-destination.gjs#L76-L83)

#### Niedrig · Das Paket enthält einen Rake-Task mit entfernter Implementierung

Der Review-Stand `64e1522` liefert `lib/tasks/nextcloud_office.rake` im
Runtime-Paket aus. Der Task `nextcloud_office:migrate_share_links`
referenziert die entfernte Klasse `ShareLinkMigration`. Der Fix-Branch
entfernt den Task. [Technical Reference](technical-reference.md#6-build-installation-maintenance-and-licensing)

Die Composer-Passwortablehnung und die Parserprobe wurden lokal
reproduziert. Die vollständigen RSpec-, System- und QUnit-Suiten wurden
für dieses Code-Review nicht erneut ausgeführt. Die Testzahlen im
Verifikationsabschnitt beziehen sich auf die dokumentierten früheren Läufe.

### Abgleich mit den Discourse-Konventionen

Für den API-Abgleich wurden der gepinnte Core `05445c3bf99` und der lokale
Core `e562694f3bb` herangezogen.

- Die aktiven Dialoge verwenden Glimmer, `DModal`, `DButton` und FormKit
  mit getypten Feldern und `field.Control`. Der Abgleich mit der
  Kompatibilitätsliste des UI Kit ergab keine alten Importpfade in den
  Plugin-Assets. Das Beitragsmenü verwendet den von Discourse vorgesehenen
  Transformer `post-menu-buttons`. [Dialog](../../assets/javascripts/discourse/components/modal/nextcloud-office-document.gjs#L140-L172) ·
  [Beitragsmenü-API](https://meta.discourse.org/t/upcoming-post-menu-changes-how-to-prepare-themes-and-plugins/341014/1)
- Das alte Dateinamen-Template mit String-Actions und `theme-i18n` liegt
  noch im Repository. Für den aktiven Code wurde keine Referenz darauf
  gefunden. Das Runtime-Paket enthält ausschließlich die Office-Dateien
  aus `templates/`. [Altes Template](../../templates/modal/nextcloud-file-name-modal.hbs#L12-L29) ·
  [Paket-Manifest](../../script/package-plugin#L15-L20)
- Der aktive Composer nutzt `composer:replace-text` für Uploads.
  Discourse unterstützt das Ereignis auf beiden geprüften Ständen. Die
  Rich-Text-Implementierung bezeichnet die Markdown-basierte Ersetzung als
  unzuverlässig und sieht dafür eine spätere Ablösung vor. Das ist der
  wichtigste Kompatibilitätspunkt für künftige Core-Upgrades.
  [Aufruf im Plugin](../../assets/javascripts/discourse/lib/office-upload-reference.js#L88-L105)
- Das manuelle Invalidieren von `popupMenuOptions` koppelt die
  Kategorie-Beschränkung an den Cache des Core-Composer. Die Onebox-Suche
  setzt außerdem die HTML-Struktur von `allowlistedgeneric` voraus,
  obwohl sie den vorgesehenen Hook `decorateCookedElement` benutzt.
  Beide Abhängigkeiten können bei Änderungen am Core wartungsrelevant
  werden. [Composer-Cache](../../assets/javascripts/discourse/services/nextcloud-office.js#L32-L56) ·
  [Onebox-Selektoren](../../assets/javascripts/discourse/lib/onebox-labels.js#L63-L99)
- Die Richtlinienklasse verwendet `Guardian.new(user)`. Die
  Workspace-Konvention bevorzugt `user.guardian`. Der aktuelle
  Core-Helper erzeugt denselben Guardian, daher ist das ein Stilpunkt.
  [Richtlinienklasse](../../lib/discourse_nextcloud_office/cloud_action_policy.rb#L5-L8)

### Weitere Befunde zu Beitragsänderungen und Betrieb

#### Mittel · Verworfene Composer-Erstellungen hinterlassen Nextcloud-Dateien

Der Composer legt die Datei und ihre Freigabe schon vor der Veröffentlichung
des Beitrags an. Wer die laufende Erstellung abbricht oder den Entwurf nach
erfolgreicher Erstellung verwirft, hinterlässt die Datei und gegebenenfalls
ihre Freigabe in Nextcloud. Der Befund ergibt sich aus dem aktuellen
Composer- und Serverablauf. [Composer-Ablauf](functional-guide.md#2-create-a-document-from-a-template) ·
[Dateierstellung und Freigabe](../../lib/discourse_nextcloud_office/operation_runner.rb#L39-L44)

Bei einem ausdrücklich bestätigten Abbruch soll das Plugin die ungenutzte,
für genau diesen Vorgang angelegte Datei samt zugehöriger Freigabe löschen.
Der Folgechange legt fest, welche Aktionen den Abbruch bestätigen und wie
die Datei dem verworfenen Entwurf zugeordnet wird. Ein Entwurfswechsel lässt
das Dokument zur späteren Nutzung verfügbar. Bei einer verlorenen Antwort
bleibt die Wiederaufnahme über denselben Vorgangsschlüssel möglich.

Für die Abnahme sind ein Abbruch während der Erstellung, das Verwerfen nach
erfolgreicher Erstellung und wiederholte Abbruchanfragen zu prüfen. Bereits
veröffentlichte, bearbeitete oder anderweitig verwendete Dateien schließen
die Bereinigung aus. Nextcloud 35.0.2 prüft `If-Match` vor dem eigentlichen
Löschen. Der Nachweis zur sicheren Löschung muss deshalb auch Änderungen
zwischen Prüfung und Löschung abdecken. Die Umsetzung gehört in einen
eigenen Folgechange zur Bereinigung.
[Löschschutz am geprüften Nextcloud-Stand](../development/verification.md#blocker-für-harden-office-lifecycle-and-ui-atomarer-löschschutz)

Der [OpenSpec-Vorschlag](../../openspec/changes/discard-private-office-drafts/proposal.md)
hält neue Vorlagen vor der Freigabe privat. Nach einer bewussten Vorabfreigabe
für Collabora bleibt die Datei erhalten. Der gepinnte Core verwendet
`composer:cancelled` auch beim Speichern und Schließen. Einen geeigneten
Integrationspunkt für das bestätigte Verwerfen und die Isolation des
Nextcloud-Entwurfsbereichs muss die Abnahme belegen.

**Lokal umgesetzt und geprüft am 6. Dezember 2026.** Auf
`05445c3bf99` verwendet das Plugin die bestätigte Aktion
**Privaten Office-Entwurf löschen** unter **Office-Entwürfe verwalten**.
Die globalen Composer-Ereignisse sind kein eindeutiges Löschsignal.
Der optionale Nextcloud-Ordner blieb beim
Speichern und Schließen unberührt. Discourse löschte und veröffentlichte
private Testvorlagen in beiden Editoren. Bei gleichzeitiger Freigabe und
Bereinigung gab es einmal HTTP 200 und einmal HTTP 409. Nach dem Verwerfen
des Forumsentwurfs blieb die freigegebene Datei erreichbar. Auch die zuvor
in Collabora gespeicherte Änderung war im heruntergeladenen DOCX
weiterhin nachweisbar. Die lokale Nextcloud
`35.0.2` verweigerte einem separaten Konto und anonymen Anfragen den
Zugriff auf den privaten Ordner. Der Zielbetrieb muss die Isolation für
sein Dienstkonto und seinen Ordner vor Aktivierung erneut bestätigen.

147 Request- und Modelltests und 71 QUnit-Tests bestanden am gepinnten
Core. Acht fokussierte Request-Tests prüften die Bindung an
Entwurf und Ziel, unklare Antworten und den Passwortschutz.

Am 7. Dezember fehlte auf der lokalen Entwicklungsdatenbank hinter
Port 3000 die additive Migration `20261206144415`. Die normale
Vorlagenerstellung meldete deshalb HTTP 500 mit
`UnknownAttributeError` für `draft_context`. Nach dem Nachziehen der
Migration und Neuladen von Rails lieferte die Browserprüfung HTTP 200
und öffnete die passwortlose Nextcloud-Freigabe. Beim Rollout die
Migration vor dem Start der neuen Rails-Worker ausführen.

#### Offen · Beim Öffnen eines Office-Links direkt in Collabora ankommen

Der kurze sichtbare Nextcloud-Ladebildschirm soll ein eigenes Design
bekommen. Beim Klick aus Discourse soll der Übergang wie ein direkter
Start von Collabora wirken. In der Browserabnahme den ersten sichtbaren
Frame, langsames Laden und einen fehlgeschlagenen Editorstart prüfen.
Falls der Link geschützt ist, bleibt die Passwortabfrage erreichbar.
Auch die Vorschau des Links im Beitrag und das Öffnen in einem neuen Tab
prüfen.

Die lokale Probe am 7. Dezember 2026 auf Nextcloud `35.0.2` und
Richdocuments `12.0.2` zeigte zuerst die öffentliche Freigabeseite
mit Nextcloud-Kopfzeile. Danach übernahm der Office-Viewer mit
`.office-viewer__loading-overlay`, bis der Collabora-Editor bereit war.
Ein im Browser zugeschalteter CSS-Prototyp gestaltete den zweiten
Ladezustand um. Die zuvor sichtbare Kopfzeile blieb bestehen. Bei
verzögertem Editorstart verschwand die Gestaltung, sobald Collabora
bereit war. Bei absichtlich unterbrochenem Start blieb die native
Fehlermeldung im Office-Viewer sichtbar. Die Gestaltung war nur während
des sichtbaren Spinners aktiv.

Für die Umsetzung soll das Nextcloud-seitige Branding auch die erste
Phase abdecken. Eine Änderung am öffentlichen Layout braucht eine
eindeutige Kennzeichnung von Office-Freigaben. Der Eintrag des
Richdocuments-Skripts allein reicht dafür nicht aus. Die kanonische
Freigabe-URL dient weiterhin der Discourse-Vorschau. Passwort- und
Gastabfrage bleiben als eigene sichtbare Zustände erhalten.
[Öffentliche Ladeereignisse von Richdocuments](https://github.com/nextcloud/richdocuments/blob/main/docs/frontend-integration.md#files-app-scope) ·
[Nextcloud Custom CSS](https://apps.nextcloud.com/apps/theming_customcss)

Am 8. Dezember 2026 wurde die **öffentliche Passwortabfrage** auf der
lokalen Nextcloud mit Wiblio-Office-Logo, Buchillustration und türkisem
Hintergrund gestaltet. Das CSS nutzt den serverseitigen Marker der
öffentlichen Passwortseite und bleibt nach dem Laden des Vue-Formulars
aktiv. Die Tests auf Desktop und Mobilgerät prüften sichtbare
Eingabefelder und passende Breite. Nach einem falschen Passwort blieb die
native Fehlermeldung sichtbar. Mit richtigem Passwort öffnete Collabora.
Die normale Kontoanmeldung und passwortlose Freigaben verwenden ihr
bisheriges Layout. Der direkte Übergang für passwortlose Freigaben
bleibt als eigener Prüfschritt offen.
Die weiße Formularbox richtet Passwort-Label und Augen-Icon mittig
aus. Beim Fokus oder bei Eingabe gleitet das Label nach oben. Der
Fokus ist mit einer einzelnen 2-Pixel-Outline markiert. Die
Buchillustration erhält unten und rechts einen leichten Anschnitt.
[Dateien und Einrichtung der Passwortseite](../development/nextcloud-branding/README.md)

#### Offen · Private Altentwürfe bereinigen und Office-Links wiederfinden

Private Vorlagendateien können liegen bleiben, wenn Nutzende den
Forumsentwurf ohne die Office-Löschaktion verwerfen. Nach einer begonnenen
Freigabe bleiben Dateien absichtlich erhalten. In der getesteten
Konfiguration liegen auch später freigegebene Vorlagen im Entwurfsordner.
Das Journal speichert die Herkunft und den Freigabezustand. Seine
Bereinigungsroutine entfernt ausschließlich lokale Einträge und räumt
Nextcloud-Dateien nicht auf.

Für einen Folgechange zunächst ein tägliches Protokoll ohne Löschung
vorsehen. Kandidaten sind vom Plugin angelegte, unveränderte, nie
freigegebene Privatdateien in einem nachweislich isolierten Ordner, die
seit mindestens 30 Tagen keinem gespeicherten Entwurf mehr zugeordnet
sind. Aktive Entwürfe behalten ihre Datei. Vor dem Löschen unter derselben
Vorgangssperre wie bei der Freigabe erneut Entwurfsbindung, Nextcloud-Ziel,
Dateiidentität und Freigabezustand prüfen. Unbestätigte Uploads und
begonnene Freigaben zur manuellen Prüfung ausweisen. Zuerst Anzahl und
Speichervolumen der Kandidaten ermitteln. Papierkorb oder Wiederherstellung
für die Zielkonfiguration separat prüfen.

Eine Discourse-Ansicht für berechtigte Nutzende soll ermöglichen, einen
bereits ausgegebenen Link wiederzufinden, auch wenn er in keinem Beitrag
mehr steht. Die Zulässigkeit der Anzeige serverseitig anhand des
ursprünglichen Vorgangs und der aktuellen Berechtigung prüfen.

##### Offen · Temporäre Office-Menüs ersetzen oder entfernen

Die beiden bestehenden Menüpunkte wecken die Erwartung eines
Dateiverlaufs. **Office-Uploads prüfen** führt regulär angehängte Dateien
und deren Transferentscheidungen. Eine im Composer aus Vorlage erstellte
Datei taucht dort nicht auf. **Letztes Office-Dokument öffnen** hält das
letzte freigegebene Ergebnis im Speicher der geladenen Discourse-Seite.
Beim Neuladen und in einem neuen Tab ist es wieder leer.

- Beide Menüpunkte durch eine dauerhaft in Discourse verfügbare
  Office-Historie ersetzen, sofern sich die Berechtigungen dafür
  zuverlässig prüfen lassen. Eine freigegebene Vorlage und eine
  übertragene Office-Datei müssen nach Neuladen, im neuen Tab und im
  nächsten Beitrag wieder auffindbar sein. Das gilt auch für eine
  Freigabe, deren Link nie in einem Beitrag veröffentlicht wurde.
- Die bisherigen Menüpunkte entfernen, wenn die verlässliche Historie
  vorerst nicht umgesetzt wird. Offene Upload-Entscheidungen bleiben
  dann direkt im jeweiligen Composer-Entwurf erreichbar.

##### Technische Prüfung · Verzeichnis aus veröffentlichten Beiträgen

Die lesenden Plugin-Endpunkte für eigene Beitragsfundstellen, eigene
gespeicherte Office-Entwürfe und Kategoriefundstellen sind umgesetzt.
Der [OpenSpec-Change](../../openspec/changes/list-office-document-links/proposal.md)
beschreibt die API und ihre Nachweise. Die Kategorienavigation hat einen
[Dokument-Dialog](../../openspec/changes/show-category-office-documents/design.md)
mit gruppierten Fundstellen. Die persönliche Ansicht und der Austausch der
Composer-Menüs bleiben offen.

Eine erste Fassung kann die vorhandenen `TopicLink`-Einträge in Discourse
lesen. Core erfasst anklickbare Links und Oneboxes beim Anlegen und
Bearbeiten eines Beitrags. Damit lassen sich auch ältere Beiträge finden.
In der lokalen Testdatenbank waren vier Nextcloud-Freigabelinks aus drei
Beiträgen in drei Kategorien im Index vorhanden. Der Stichprobentest
umfasste `/s/`-Links. Die direkte Office-URL bleibt ein eigener Testfall.

- **Eigene Dokumentlinks.** Die Beiträge der angemeldeten Person nach
  aktuell sichtbaren Office-Links durchsuchen. Das deckt veröffentlichte
  eigene Links ab. Für Links aus Beiträgen anderer oder nie veröffentlichte
  Dateien wären getrennte Anforderungen nötig.
- **Dokumente in dieser Auswahl.** Dieselbe Abfrage auf Themen der
  ausgewählten Kategorie anwenden. Die Auswahl folgt dem Unterkategorienfilter.
  Treffer führen zum konkreten Beitrag und zeigen seine Kategorie, auch wenn
  der Link in einer Antwort steht. Mehrfache Erwähnungen derselben
  Freigabe über Nextcloud-Ziel und Freigabe-Token erkennen und die sichtbaren
  Fundstellen erhalten. Tokens bleiben für die Kategorieansicht serverseitig.
- **Leserechte.** Vor der Ausgabe die aktuelle Kategorie- und
  Beitragssichtbarkeit mit dem Guardian der anfragenden Person prüfen.
  Direkt erreichbare, aber ungelistete Themen gehören in der Kategorieansicht
  nicht automatisch zu den auffindbaren Treffern. PNs, gelöschte oder
  versteckte Inhalte und Moderationsbeiträge für die erste Fassung auslassen.
  Der geprüfte Ziel-Core `05445c3bf99` hat die neueren `can_discover_topic?`
  und `filter_visible_posts` nicht. `Post.secured`, bestehende Guardian-
  Prüfungen und die Auflistungsregeln des Zielstands verwenden.
- **Erkennung.** Kandidaten nach Nextcloud-Host eingrenzen und die URL mit
  `OfficeUrl.token_for` prüfen. `/s/` allein beweist weder Office-Dateityp
  noch Besitz oder aktuelle Erreichbarkeit. Ohne zusätzliche Metadaten das
  Verzeichnis als Sammlung von Freigabelinks behandeln. Zunächst mit
  Beitragstitel und vorhandenem Linktext arbeiten, sofern der Linktext keine
  nackte URL ist. Die Abfrage braucht keine Nextcloud-Anfragen und paginiert
  serverseitig. Einen eigenen Index erst bei messbarem Bedarf vorsehen.

Vor der Umsetzung gültige Freigabe- und Direktlinks, Oneboxes, Codeblöcke,
Zitate, mehrfach gepostete Links, entfernte Links und verschobene Themen
prüfen. Kategorie- und Beitragssichtbarkeit mit berechtigten und
unberechtigten Konten auf dem Ziel-Core nachweisen. Das Vorgangsjournal
ist auf Wiederaufnahme ausgelegt und erlaubt die Bereinigung abgeschlossener
Vorgänge ohne Entwurfsbindung nach sieben Tagen. Ein späterer Verlauf auch
für nie veröffentlichte Links braucht eine eigene dauerhafte Aufzeichnung.
[URL-Erkennung](../../lib/discourse_nextcloud_office/office_url.rb#L96) ·
[Journal-Aufbewahrung](../../app/models/discourse_nextcloud_office/operation.rb#L81)

#### Mittel · Das Ersetzen eines Anhangs kann eigenen Beitragstext entfernen

Die Ersetzung behandelt bis zu 40 beliebige Zeichen in Klammern unmittelbar
nach einem Markdown-Anhang als Dateigrößenangabe. Eine Ruby-Probe am
unveränderten Ersetzungscode bestätigt, dass bei
`[Plan](upload://fixture.docx) (Stand Dezember)` der Zusatz
`(Stand Dezember)` aus der neuen Fassung verschwindet. Mit einer
Dateigrößenangabe zwischen Anhang und Zusatz blieb der Zusatz in der Probe
erhalten. Der Functional Guide verspricht, nur die ausgewählte Referenz zu
ersetzen. [Ersetzungslogik](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L157-L174) ·
[Erwartetes Verhalten](functional-guide.md#copy-one-published-attachment-to-nextcloud)

#### Mittel · Die lokale Einrichtung scheitert mit erweiterten Share-Rechten

Beim Aufbau der lokalen Nextcloud-`35.0.2`-Instanz hat Nextcloud einer
Freigabe zusätzlich das Recht zur Weiterfreigabe gegeben. Das Plugin
erwartete den Rechtewert 3 (Lesen und Bearbeiten) und wies den erhaltenen
Wert 19 zurück. Der Composer erhält in diesem Fall einen generischen
HTTP 502, obwohl bereits eine Datei in Nextcloud liegt. Die Ablehnung
schützt vor weiteren Rechten. Den dafür relevanten Konfigurationspunkt
beschreiben Serververtrag und Abnahmematrix. Er fehlt in den
Installationsschritten des Betriebsrunbooks.
[Rechteprüfung](../../lib/discourse_nextcloud_office/shares.rb#L75-L82) ·
[Serververtrag](../development/server-contract.md#nextcloud-transport) ·
[Installation](../development/operations.md#voraussetzungen-und-installation)

#### Mittel · Die Office-Korrelations-ID ist allein schlecht zur Diagnose nutzbar

Der Guide bittet bei anhaltenden Fehlern um die Office-Korrelations-ID.
Der Controller schreibt sie in die Antwort und den Request-Kontext.
Das Plugin legt sie weder im Vorgangsjournal ab noch protokolliert es
eine Zuordnung zu Fehlerphase und Vorgang. Eine Suche nach der gemeldeten
Kennung im lokalen Entwicklungslog ergab keinen Treffer. Bei generischen
502-Antworten fehlt so im normalen Review-Setup die Verbindung von der
Meldung zur Ursache. Separat konfigurierte Proxy-Logs können die
Antwort-Header erfassen. [Controller](../../app/controllers/discourse_nextcloud_office/application_controller.rb#L36-L43) ·
[Supporthinweis](functional-guide.md#9-check-expected-errors-and-outcomes)

#### Niedrig · Ein erfolgreicher Import wird nach verlorener Antwort als Konflikt gemeldet

Das ist das durch den Request-Spec festgeschriebene Verhalten. Dieselbe
Anfrage nach einem erfolgreichen Import erzeugt keinen weiteren Upload,
liefert aber HTTP 409. Die UI aktualisiert den Beitrag und lässt
Nutzende am neuen Anhang erkennen, ob der Import erfolgreich war. Der
Nachweis ist damit indirekt. Der Statusendpunkt gilt nur für die
Vorgänge im separaten Journal für Cloud-Kopien.
[Request-Spec](../../spec/requests/office_collaboration_endings_spec.rb#L311) ·
[Statusendpunkt](../../app/controllers/discourse_nextcloud_office/operations_controller.rb#L59-L66)

**Auf dem Fix-Branch umgesetzt (`85c13a6`).** Nach einer unklaren Antwort kann derselbe
Nutzer den Import im Dialog mit unveränderter Auswahl wiederholen. Der
Server bestätigt den gespeicherten Import, wenn die Anfrage und der
aktuelle Beitragsstand dem Abschluss entsprechen. Andernfalls bleibt bei
veraltetem Beitragsstand HTTP 409 bestehen. Der Regressionstest prüft
identische Erfolgsantworten, genau einen Upload, genau eine Beitragsrevision
und genau einen Nextcloud-Download. Auf Discourse `2026.10.0`
(`05445c3bf99`) bestanden 139 Request- und Modelltests und 71 QUnit-Tests.
Der Browsertest prüft dieselben Anfragedaten und die Erfolgsbestätigung
nach einer unklaren Antwort.

### Testlücken zu den Review-Befunden

| Priorität | Fehlendes Verhalten im Test | Vorhandene Abdeckung |
| --- | --- | --- |
| Hoch | Eine wiederverwendete Freigabe muss zu der angeforderten Schutzart passen. Ein Link mit schwächerem Schutz darf nicht in den Beitrag geschrieben werden. | Der Share-Adapter prüft den Passwortmarker bei der Erstellung. Der Request-Spec zur Wiederverwendung prüft den Fall mit gleichbleibendem Schutz. [Adapter](../../spec/lib/discourse_nextcloud_office/shares_spec.rb#L74) · [Request](../../spec/requests/office_attachment_promotions_spec.rb#L246) |
| Hoch | Nach einer bestätigten Passwortablehnung zeigt der Composer einen korrigierbaren Fehler. Nach der Korrektur entstehen höchstens eine Datei und eine Freigabe. Bei unbekanntem Ausgang bleibt die Wiederholung mit denselben Eingaben möglich. | Adaptertest für die Ablehnung, Request-Spec für einen verlorenen Share-Response und QUnit-Test für einen generischen 502 mit unveränderten Eingaben. [Adapter](../../spec/lib/discourse_nextcloud_office/shares_spec.rb#L90) · [Request](../../spec/requests/office_operations_spec.rb#L299) · [QUnit](../../test/javascripts/acceptance/office-document-test.js#L180) |
| Mittel | Der Austausch eines Anhangs erhält direkt folgenden eigenen Klammertext. Ein Freigabelink mit Satzzeichen wird erkannt, eine URL im Codeblock bietet keinen Import an. | Der Promotion-Spec prüft umgebenden Text in eigenen Absätzen und doppelte Referenzen. [Request](../../spec/requests/office_attachment_promotions_spec.rb#L166) |
| Mittel | Zwei tatsächlich überlappende Übertragungen derselben veröffentlichten Referenz können höchstens eine Kopie und eine Revision erzeugen. Das Journal bleibt danach im abgeschlossenen Zustand. | Der bestehende Spec simuliert eine zwischenzeitliche Beitragsänderung und führt danach einen weiteren Request aus. [Request](../../spec/requests/office_attachment_promotions_spec.rb#L246) |
| Mittel | Wenn der echte Rich-Text-Editor die Ersetzung auslässt, meldet der Composer den weiter vorhandenen Anhang und hält den Freigabelink erreichbar. | Die Editor-Integration prüft erfolgreiche Ersetzungen und geänderte Entwürfe. Der Dialogtest für eine nicht erfolgte Ersetzung bekommt das Ergebnis als Stub. [Integration](../../test/javascripts/integration/office-upload-completion-test.gjs#L133) · [Dialogtest](../../test/javascripts/acceptance/office-destination-test.js#L165) |

Für die Live-Abnahme am VOEBB-Zielstand ist der vollständige Rundlauf einer
öffentlich herunterladbaren Testdatei über Composer, Bearbeitung und Speichern
in Collabora sowie Rückimport in einen Discourse-Beitrag zu wiederholen.
Für geschützte Links ist die Passworteingabe im Browser ein eigener Prüffall.
Die vorhandenen Systemtests verwenden gestubbte Nextcloud-Antworten.
[Integrationsnachweise](technical-reference.md#7-verification-and-release-status)

### Pflichtpunkt für die Abnahme · d-compat

GitHub meldete am 4. Dezember 2026 den Default-Branch `main` auf
`2ac19e8` und den Review-Branch `feat/nextcloud-office-extensions` auf
`64e1522`. Es gibt im Remote keine `d-compat/*`-Branches. Der Review-Branch
enthält weder einen Workflow zur Branch-Erstellung noch eine
`.discourse-compatibility`-Datei. Er enthält bereits die Mindestversion
`2026.10.0`, die Dokumentation für diesen Core-Stand und eine auf dessen
Commit gepinnte Plugin-CI. [Plugin-Metadaten](../../plugin.rb#L3-L8) ·
[Plugin-CI](../../.github/workflows/discourse-plugin.yml) ·
[Nachweis am Ziel-Core](../development/discourse-2026-10-compatibility.md)

Die automatische Auswahl eines `d-compat/YYYY.M`-Branches erfolgt
beim Update eines Git-Checkouts, der dem Default-Branch folgt. Eine
Installation mit explizit gewähltem `extensions`-Branch wählt diesen
Kompatibilitäts-Branch nicht automatisch. Der aktuelle Default-Branch
enthält noch die alte Theme-/PHP-Integration. Die bestehende Installation
auf dem Review-Branch weist darum weder die automatische Auswahl noch
die Update-Strecke vom vorgesehenen Plugin-Default nach.

Für eine Abnahme auf `2026.10.x` ist `d-compat/2026.10` der passende erste
Branch. Der ausgewählte Commit muss auf dem tatsächlich eingesetzten
Patchstand geprüft werden. Der offizielle Workflow erstellt
Versionszweige anhand von Git-Historie und Release-Tags. Ein grüner
Branch-Erstellungsworkflow ersetzt keinen Plugin-Test auf dem Ziel-Core.
Falls der Projekt-Zielstand unter `2026.10.0` liegt, muss die
Mindestversion als eigener Kompatibilitätspunkt geprüft werden.
[Discourse-Plugin-Skeleton](https://github.com/discourse/discourse-plugin-skeleton/blob/main/.github/workflows/d-compat-branch.yml)

### OpenSpec im Review und bei Folgeänderungen

OpenSpec ist im Plugin-Repository eingerichtet. Im geprüften Stand liegen
zehn Changes unter `openspec/changes/`. `openspec/specs/` und das Archiv
enthalten nur Platzhalter. Dadurch fehlt eine konsolidierte Beschreibung des
aktuellen Solls. Der Projektkontext nennt noch die alte Theme-/PHP-Laufzeit.
Ein älterer Import-Change verlangt die Löschung in Nextcloud. Der spätere
Change zur Härtung beschreibt den tatsächlich implementierten Import ohne
Löschung. Vor der nächsten Umsetzung sollten die Verantwortlichen für die
betroffene Funktion den gültigen Stand bestätigen und den OpenSpec-Kontext
gezielt aktualisieren. [Projektkontext](../../openspec/config.yaml#L1-L24) ·
[Älterer Import-Change](../../openspec/changes/toggle-nextcloud-editing/specs/office-collaboration-toggle/spec.md#L65-L78) ·
[Heutiger Import](../../openspec/changes/harden-office-lifecycle-and-ui/specs/office-collaboration-toggle/spec.md) ·
[ADR zum Import](../adr/0008-non-destructive-office-import.md)

- Passwortschutz bei der Wiederverwendung einer Freigabe und eindeutige
  Übertragung einer veröffentlichten Referenz sind bereits spezifiziert.
  Diese Findings können mit Soll-Referenz und Regressionstest weitergegeben
  werden. Der Textverlust bei der Ersetzung braucht ebenfalls einen
  Regressionstest. [Bestehende Anforderungen zur
  Übertragung](../../openspec/changes/choose-office-upload-destination/specs/office-attachment-promotion/spec.md#L41-L60) ·
  [Wiederholungen](../../openspec/changes/choose-office-upload-destination/specs/office-attachment-promotion/spec.md#L83-L96)
- Ein kleiner neuer Change ist für die **Korrektur nach bestätigter
  Passwortablehnung** sinnvoll. Die bestehende Spezifikation schließt
  einen ungeschützten Erfolgslink aus und lehnt geänderte Nutzlast unter
  demselben Vorgangsschlüssel ab. Der neue Change muss festlegen, wie eine
  Korrektur angeboten wird, wann die bereits angelegte Datei weiterverwendet
  werden darf und wie der Wiederanlauf bei einem Timeout erhalten bleibt.
  Betroffen sind `office-composer` und `office-storage-operations`.
  [Bestehendes Soll für
  Freigaben](../../openspec/changes/migrate-office-integration-to-plugin/specs/office-storage-operations/spec.md#L50-L77)
- Die `d-compat`-Pflicht gehört in die Freigabe- und Testkriterien.
  Die Bereinigung nach einem ausdrücklich bestätigten Composer-Abbruch
  braucht einen eigenen Folgechange für `office-composer` und
  `office-storage-operations`. Der bestehende Vertrag sieht vorerst den
  Erhalt der Nextcloud-Dateien bei Teilfehlern vor. Reine Korrekturen am
  Runbook können in den Review-Findings bleiben. Umsetzung und Archivierung der
  OpenSpec-Änderungen brauchen die im Repository beschriebene Freigabe.
  [Bestehender Vertrag für Teilfehler](../../openspec/changes/migrate-office-integration-to-plugin/specs/office-storage-operations/spec.md#requirement-teilfehler-sicher-auflösen) ·
  [Projektablauf](../development/README.md#arbeitsablauf)

### Prioritäten der Nachprüfung auf `64e1522`

1. **Leserecht am geschützten Quell-Upload bei veröffentlichten Anhängen.**
   Der Composer-Pfad prüft das Leserecht bei einem Upload, der an einen
   geschützten Beitrag gebunden ist. Die Übertragung veröffentlichter
   Anhänge prüft am Leseaufruf die Berechtigung am Zielbeitrag und
   verwendet einen Upload aus dessen Referenzliste. Core speichert
   Upload-Referenz und Zugriffsschutz getrennt. Bei einem geschützten
   Upload mit abweichendem Zugriffsschutz muss am Ziel-Core belegt sein,
   dass nur berechtigte Nutzer die Datei nach Nextcloud übertragen können.
   Die bisherige Request-Abdeckung zur verlorenen Quellberechtigung gilt
   für den Composer-Pfad. Für die Promotion ist dies ein offener
   Prüfpunkt aus dem Code-Review.
   [Composer-Quelle](../../lib/discourse_nextcloud_office/upload_source.rb#L8-L15) ·
   [Leseaufruf der Promotion](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L108-L116) ·
   [Vorhandener Request-Spec](../../spec/requests/office_upload_transfers_spec.rb#L165)
2. **Wiederaufnahme mit geänderten Rahmenbedingungen.** Für eine
   verifizierte, noch nicht im Beitrag angewendete Freigabe sowohl den
   angeforderten Schutz als auch die Bindung an dieselbe Anfrage prüfen.
   Ein vorhandener Passwortmarker allein belegt nicht, dass die Freigabe
   zur aktuellen Anfrage passt. Den Übergang mit zwei überlappenden
   Anfragen prüfen und genau eine Cloud-Kopie sowie eine
   Beitragsrevision verlangen. Separater Betriebsfall ist die
   Umstellung von Nextcloud-Host, Dienstkonto oder Zielordner bei
   offenen Vorgängen. Der Fingerprint enthält diese Konfiguration
   nicht. Abgeschlossene Ergebnisse können nach dem Wechsel weiterhin
   den gespeicherten alten Link liefern. Für Altvorgänge muss geklärt
   sein, welche Ergebnisse weiterhin angezeigt werden dürfen und
   welche Vorgänge beim Wechsel anzuhalten sind.
   [Gespeicherte Freigabe](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L88-L105) ·
   [Fingerprint](../../app/models/discourse_nextcloud_office/operation.rb#L31-L43) ·
   [Replay](../../lib/discourse_nextcloud_office/operation_runner.rb#L21-L43)
3. **Abnahme auf dem tatsächlichen Ziel-Stack.** GitHub Actions meldete
   bei der erneuten Abfrage für `feat/nextcloud-office-extensions` und
   `64e1522` jeweils null Läufe. Für den gewählten Discourse-Patchstand
   fehlen deshalb ein nachweisbarer CI-Lauf für den freizugebenden Commit
   und die Prüfung der automatischen `d-compat`-Auswahl. Den kompletten
   Office-Rundlauf danach mit den produktionsnahen Einstellungen des
   Test-Nextcloud-Servers prüfen, insbesondere Passwortregeln und
   öffentliche Freigaberechte.
   [GitHub Actions für den Branch](https://github.com/rstockm/discourse-nextcloud-word/actions?query=branch%3Afeat%2Fnextcloud-office-extensions) ·
   [Grenzen der vorhandenen Nachweise](technical-reference.md#7-verification-and-release-status)

### Lokale Nachprüfung auf `64e1522`

- **Quellberechtigung.** Der Pfad für veröffentlichte Anhänge prüft
  das Bearbeitungsrecht am Beitrag und ermittelt die Datei über dessen
  Upload-Referenzen. Core hält die Referenz und den Zugriffsschutz des
  Uploads getrennt. Beim normalen Abruf eines geschützten Uploads prüft
  Core die Berechtigung vor der Auslieferung. Die Promotion enthält
  beim eigenen Zugriff auf den Dateispeicher keine entsprechende
  Prüfung der Quelle. Das ist am Code belegt. Eine tatsächliche
  Offenlegung wurde in dieser Nachprüfung nicht getestet.
  [Promotion](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb#L88-L125) ·
  [Referenzermittlung](../../lib/discourse_nextcloud_office/post_attachment_inventory.rb#L35-L40)
- **Parallele Übertragung reproduziert.** Zwei lokale Aufrufe des
  Promotion-Services starteten mit demselben wartenden Vorgang, zwei
  gültigen Schlüsseln und einer regulär berechtigten Testperson. Beide
  hatten den wartenden Zustand gelesen, bevor sie die Redis-Sperre
  anforderten. Gegen die echte lokale Nextcloud entstanden zwei
  bestätigte Cloud-Kopien und eine Beitragsrevision. Die Aufrufe
  lieferten Erfolg und `post_changed`. Im Journal blieb
  `remote_verified` statt `applied` stehen. Der synthetische Beitrag
  hat auf der lokalen Instanz die Topic-ID 109.
- **Altes Freigabeergebnis nach Wechsel der Konfiguration bestätigt.**
  Für die Wiederholung einer abgeschlossenen Vorlagenerstellung wurde
  dem Runner eine andere Basis-URL, ein anderes Dienstkonto und ein
  anderer Ordner übergeben. Er lieferte den Link der vorherigen
  Instanz aus dem Journal. Die Probe änderte die Site Settings nicht
  und machte keinen Netzwerkaufruf an das neue Ziel.
- **`d-compat`-Auswahl lokal geprüft.** Core `e562694f3bb` wählte in
  einem temporären Git-Repository auf dem Default-Branch den
  passenden Ref `d-compat/2026.12`. Bei einem explizit gewählten
  Branch blieb die automatische Auswahl aus. Die Auswahl des
  produktiven Plugin-Artefakts auf dem konkreten VOEBB-Zielstand
  bleibt ein eigener Freigabepunkt.
- **Vollständiger Browser-Rundlauf lokal bestanden.** Chromium mit
  einem dedizierten lokalen Testkonto erstellte die DOCX-Vorlage über
  den Composer und veröffentlichte sie in einem synthetischen
  Beitrag. Die Änderung wurde in Collabora gespeichert und war im
  Nextcloud-Download nachweisbar. Der Import ersetzte den Link durch
  einen Discourse-Anhang. Dessen DOCX-Inhalt enthielt dieselbe
  Änderung. Der umgebende Beitragstext blieb erhalten und die
  ursprüngliche Nextcloud-Freigabe lieferte weiterhin die bearbeitete
  Datei. Getestet mit Discourse-Core `e562694f3bb`, Nextcloud
  `35.0.2` und dem integrierten CODE. Der synthetische Beitrag hat
  auf der lokalen Instanz die Topic-ID 110.
- **Passwortgeschützte Freigabe im Browser ebenfalls geprüft.**
  Der Composer erzeugte die Freigabe mit einem synthetischen
  Passwort. Nextcloud zeigte die Passwortabfrage. Nach Eingabe
  des richtigen Passworts lud Collabora das Dokument.
- **GitHub CI.** Die Abnahme folgt nach dem Transfer des
  Plugin-Repositories zu VOEBB.

### Empfohlene Dokumentationsänderungen zur Weitergabe

- **Functional Guide, Vorlagenerstellung und Fehlerhilfe.** Erläutern,
  dass eine Wiederholung mit denselben Eingaben für einen Timeout oder
  unklaren Ausgang gedacht ist. Eine bestätigte Passwortablehnung kann
  in diesem Review-Stand ebenfalls als `operation_unknown` erscheinen.
  Eine Korrektur im selben Vorgang kann zum Konflikt führen. Die Kopie
  kann zu diesem Zeitpunkt bereits in Nextcloud liegen.
  [Vorlagenerstellung](functional-guide.md#2-create-a-document-from-a-template) ·
  [Fehlerhilfe](functional-guide.md#9-check-expected-errors-and-outcomes)
- **Functional Guide, veröffentlichte Anhänge.** Den möglichen Verlust
  eines Klammerzusatzes unmittelbar nach der ersetzten Referenz als
  Einschränkung des Review-Stands aufnehmen. Die Erhaltung fremden
  Beitragstexts bleibt das Soll.
  [Veröffentlichte Anhänge](functional-guide.md#copy-one-published-attachment-to-nextcloud)
- **Technical Reference, Berechtigungen und Freigaben.** Die unabhängige
  Quellprüfung dem Composer-Upload zuordnen und die offene Prüfung für
  veröffentlichte Anhänge benennen. Die Passwortprüfung für neu
  verifizierte Freigaben beschreiben und die davon abweichende
  Wiederverwendung einer bereits gespeicherten Freigabe kenntlich machen.
  [Berechtigungen](technical-reference.md#4-endpoints-configuration-and-authorization) ·
  [Freigaben](technical-reference.md#5-validation-nextcloud-transport-and-persistence)
- **Technical Reference, Nachweise.** Den bestandenen lokalen
  DOCX-Browser-Rundlauf und die separate Passwortabfrage für `64e1522`
  mit Core- und Nextcloud-Version ergänzen. Den historischen Testlauf
  am gepinnten Core getrennt davon ausweisen. Die Abnahme von
  `d-compat` auf dem VOEBB-Zielstand sowie GitHub CI nach dem Umzug
  offen führen.
  [Verifikation](technical-reference.md#7-verification-and-release-status)
- **Betriebsrunbook, Einrichtung.** Die Prüfung der Föderation
  öffentlicher Links bei der Installation ergänzen. Nextcloud muss
  Lese- und Bearbeitungsrechte ohne zusätzliches Weiterfreigaberecht
  liefern. Wenn Nextcloud die Rechte erweitert, kann bereits eine
  Kopie vorliegen, obwohl Discourse einen Fehler meldet.
  [Installationsvoraussetzungen](../development/operations.md#voraussetzungen-und-installation)
