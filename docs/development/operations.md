# Betrieb von Wiblio Office

Dieses Runbook beschreibt die Einrichtung für eine eigene Testinstanz. Die
[englische Funktionsanleitung](../review/functional-guide.md) enthält die
vollständigen Klickstrecken und Einstellungen.

## Voraussetzungen und Installation

- Discourse 2026.10.0, lokal geprüft gegen
  `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. Andere Versionen vor Nutzung prüfen.
- Nextcloud mit WebDAV, OCS v2 und aktiviertem Nextcloud Office mit Collabora.
  Discourse erreicht Nextcloud per HTTPS mit gültiger Zertifikatskette.
- Ein Nextcloud-Dienstkonto mit Schreibrecht auf den bereits bestehenden
  Zielordner und einem eigenen App-Passwort. Der Betrieb speichert das
  App-Passwort nur in der serverseitigen Discourse-Site-Einstellung.
- Office-Dateiendungen in `authorized_extensions` zulassen. Bei einem privaten
  Nextcloud-Ziel den einzelnen Host bei Bedarf in `allowed_internal_hosts`
  eintragen. Der allgemeine Schutz für ausgehende Verbindungen bleibt aktiv.

1. Discourse sichern. Den gewünschten, geprüften Plugin-Commit auswählen und
   das Plugin über den für die Instanz unterstützten Plugin-Installationsweg
   in `plugins/discourse-nextcloud-office` einrichten.
2. Alternativ `bash script/test-package-plugin` ausführen und das dadurch
   erzeugte Laufzeitarchiv `dist/discourse-nextcloud-office-<version>.tar.gz`
   verwenden. Anschließend den normalen Discourse-Rebuild und die additiven
   Datenbankmigrationen des Hosting-Setups durchführen.
3. In **Admin → Site settings → Plugins** nach `nextcloud_office` suchen.
   Basis-URL (z. B. `https://cloud.example.com`), Dienstkonto, App-Passwort,
   Zielordner und Dateilimit setzen. Erst danach `nextcloud_office_enabled`
   einschalten. Der Proxy muss das konfigurierte Dateilimit plus Multipart-
   Overhead sowie das Budget laufender Office-Anfragen zulassen.
4. Für die optionale Kategorie-Beschränkung zuerst die native Gruppenmoderation
   einschalten und die Moderationsgruppen pro Kategorie zuweisen. Danach
   `nextcloud_office_category_moderators_only` einschalten. Das ändert keine
   bestehenden Shares. In einem neuen Thema bleibt der normale Upload erhalten.

### Privaten Ordner für Office-Entwürfe einrichten

Für den privaten Vorlagenablauf einen eigenen Ordner auf der obersten
Ebene des Dienstkontos anlegen und seinen Namen in
`nextcloud_office_private_draft_folder` konfigurieren. Der Ordner muss
außerhalb des normalen Office-Zielordners liegen und ein Dienstkonto
verwenden, das ausschließlich das Plugin nutzt. Es darf keine Freigabe
des Ordners, keinen geerbten Zugriff, kein externes Laufwerk und keine
weiteren Schreibzugänge wie Sync-Clients geben. Die OCS-Prüfung vor dem
Löschen ersetzt diese betriebliche Isolation nicht. Ohne privaten Ordner
gilt der bisherige Vorlagenablauf mit unmittelbarer Freigabe.

Zur Abnahme in beiden Editoren eine Vorlage vorbereiten und unter
**Office-Entwürfe verwalten** das Löschen bestätigen. Prüfen, dass nur
diese Datei verschwindet. Speichern und Schließen darf die Datei nicht
löschen. Eine separat vorab freigegebene Vorlage muss auch nach dem
Verwerfen des Forumsentwurfs über ihre Freigabe erreichbar bleiben.

Ab Beginn einer Freigabe bleibt die Datei in Nextcloud. Das gilt auch
nach einer unklaren Antwort oder fehlgeschlagener Veröffentlichung.
Bei unbestätigtem Upload weiterhin den Vorgang und das konfigurierte
Ziel prüfen. Ein kurzzeitig fehlender Pfad kann bei einem verspäteten
Upload kein Abschlussnachweis sein. Aufbewahrte Zustände abgeschlossener
privater Vorgänge verhindern eine spätere Wiedererstellung mit
demselben Vorgangsschlüssel.

## Abnahme auf einer Testinstanz

Für eine Wiblio-Office-Instanz gibt es eine
[optionale Gestaltung öffentlicher Office-Freigaben](nextcloud-branding/README.md).

Nur synthetische Dateien und dedizierte Testkonten verwenden. Die
[Abnahmematrix](acceptance-matrix.md) trennt automatisierte und offene Prüfungen.
Für einen durchgängigen Test in beiden Composer-Editoren:

1. Word, Excel und PowerPoint je aus Vorlage erstellen, Links öffnen und eine
   Änderung in Collabora speichern; anschließend die gespeicherte Fassung erneut
   öffnen. Zwei gleiche Dateinamen müssen getrennte Dateien/Links erzeugen.
2. Eine Office-Datei regulär anhängen, einmal im Forum belassen und einmal
   explizit nach Nextcloud kopieren. Passwortschutz und Neustart einer
   unbestätigten Anfrage mit demselben Vorgang prüfen.
3. In einem veröffentlichten Beitrag genau eine von mehreren Referenzen
   umwandeln. Einen ungeschützten Office-Link anschließend als neuen
   Discourse-Anhang übernehmen und prüfen, dass Datei und Freigabe in
   Nextcloud bestehen bleiben. Ein geschützter Link muss beim Import
   kontrolliert abgewiesen werden.
4. Den Beschränkungsschalter mit einem Kategorie-Mod, einem Admin und einem
   regulären Autor prüfen. Die normalen Discourse-Anhänge müssen weiterhin
   möglich sein. Konfigurations-, Fehler-, Fokus- und Mobilfälle getrennt
   dokumentieren.

## Unbestätigter Vorgang und Rückweg

Einen unbestätigten Vorgang mit denselben Eingaben wiederholen. Keine neue
Operation starten, nur weil die Antwort fehlt. Bei anhaltendem Konflikt
nutzergebundenen Status und die Office-Korrelations-ID auswerten. Bei
Transportfehlern und Zeitüberschreitungen im Serverlog nach der ID im Eintrag
`[Wiblio Office]` suchen. Ältere Einträge tragen das Präfix `[Nextcloud Office]`.
Der Eintrag nennt die Aktion und einen
internen Fehlercode. Bei Upload- und Erstellungsfehlern kann der Eintrag auch
die numerische ID des Vorgangs im lokalen Journal enthalten. Vor manueller
Bereinigung eine etwaige Datei und Freigabe in Nextcloud mit dem eindeutig
zugeordneten Vorgang abgleichen. Antworten und
Diagnoseberichte dürfen keine App-Passwörter, Share-Passwörter oder
Zugriffslinks enthalten.

Bei Problemen `nextcloud_office_enabled` deaktivieren und bei Bedarf den
zuvor gesicherten Runtime-Stand wiederherstellen. Die Deaktivierung löscht
keine Beiträge, Uploads, Nextcloud-Dateien oder Freigaben. Die früheren Theme-
und PHP-Pfade sollten bei einer Umstellung nicht parallel aktiv sein.
