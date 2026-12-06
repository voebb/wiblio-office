# Design

## Context

Auf Discourse 2026.10.0 (`05445c3bf99`) löst
`saveAndCloseComposer` in `frontend/discourse/app/services/composer.js`
ebenfalls `composer:cancelled` aus. Ein erfolgreicher Post kann den Entwurf
über denselben Pfad wie das Verwerfen löschen und damit `draft:destroyed`
auslösen. Beide Ereignisse sind allein zu mehrdeutig für einen Löschauftrag.
Die bestehende Vorlagenerstellung gibt den Link direkt nach der
Freigabeerstellung zurück und fügt ihn in den Composer ein.

## Goals / Non-Goals

- Private Vorlagen bei einem bestätigten Abbruch bereinigen und dabei
  Speichern, Publizieren und vorgezogene Collabora-Bearbeitung sichern.
- Die Bereinigung auf Dateien dieses Changes im konfigurierten
  Nextcloud-Ziel begrenzen. Alte Vorgänge und bestehende Share-Links
  bleiben für den Betrieb verfügbar.

## Decisions

1. **Explizites Verwerfen.** Der Auftrag kommt aus einem bestätigten
   Verwerfvorgang mit der ursprünglichen Entwurfsbindung. Auf dem Ziel-Core
   ist zuerst ein geeigneter Integrationspunkt zu belegen. Falls Core
   keinen eindeutigen Hook anbietet, wird ein eigener bestätigter
   Office-Verwerfvorgang angeboten. Die Ableitung aus globalen
   Composer-Ereignissen oder dem Verschwinden eines Entwurfs reicht dafür
   nicht aus. Ein abgelehnter oder fehlgeschlagener Draft-Löschvorgang
   darf keine Office-Datei löschen.
2. **Private Vorbereitung.** Der Browser hält nur einen nicht
   zugriffsgewährenden Verweis. Der Server bindet die Datei an Nutzer,
   Entwurfsinstanz, Vorgang und Nextcloud-Ziel. Das Ziel umfasst Instanz,
   Dienstkonto und Ordner. Der Client liefert weder einen DAV-Pfad noch
   einen Share-Token für die Löschung. Die Installation muss den
   Entwurfsbereich exklusiv für das Plugin betreiben. Ein Ordnername,
   eine zufällige Dateikennung oder eine leere Share-Liste alleine
   belegen diese Isolation nicht. Geerbte Shares, synchronisierende
   Clients und weitere Schreibzugänge müssen ausgeschlossen sein.
3. **Freigabe und Verwerfen konkurrieren um denselben dauerhaften
   Zustandsübergang.** Die Freigabe sperrt die automatische Löschung
   dauerhaft, bevor der erste Share-Aufruf abgesetzt wird. Der
   Löschpfad sperrt umgekehrt sämtliche Freigabe- und
   Wiedererstellungsversuche für diesen Vorgang. Eine abgelaufene
   Sperre darf den Zustandsübergang nicht rückgängig machen.
4. **Teilfehler.** Bei einem unbekannten PUT-Ausgang ist eine kurzzeitig
   fehlende Datei kein Beleg dafür, dass der Upload beendet ist.
   Bereinigung setzt einen bestätigten Abschluss der Schreibphase und
   die eindeutige Bindung voraus. Nach einem unklaren DELETE bleibt die
   Freigabe gesperrt. Eine Wiederaufnahme prüft im selben Ziel, ob die
   gebundene Datei tatsächlich fehlt. Eine neue Datei am Pfad, ein
   abweichendes Ziel oder ein unbekannter Besitzstatus führen zum Erhalt
   der Datei und zu einem prüfbaren Status.
5. **Publikation und frühes Öffnen.** Der Composer löst die Freigabe
   vor der Veröffentlichung aus und ersetzt dabei den passenden
   Entwurfsverweis. Der Core bietet am Ziel-SHA
   `api.composerBeforeSave`. Die Umsetzung muss dessen Zusammenspiel
   mit anderen Plugins und beiden Editoren prüfen. Passwortgeschützte
   Shares behalten ihre bisherige Richtlinienprüfung. Ein Share-Passwort
   wird nicht im Discourse-Entwurf oder Journal gespeichert. Nach einem
   Entwurfswechsel kann die Eingabe beim Freigeben erneut nötig sein.

## Risks / Trade-offs

- Vorab öffnen und beim Verwerfen löschen schließen sich für dieselbe
  Datei aus. Die ausdrückliche Vorabfreigabe hält die Bearbeitung möglich.
  Sie macht den Erhalt der Datei für Nutzende sichtbar.
- Scheitert die Publikation nach Beginn der Freigabe, kann die Datei
  bestehen bleiben. Ein Retry verwendet denselben Vorgang. Das Plugin
  kann eine bereits erfolgte Weitergabe des Links nicht zuverlässig erkennen.
- Für gleichzeitige Nextcloud-Schreibzugriffe gibt es auf dem geprüften
  Stack keinen atomaren WebDAV-Versionsschutz. Der Löschpfad darf erst
  aktiviert werden, wenn der isolierte, ausschließlich über den Vorgang
  beschreibbare Entwurfsbereich am Ziel nachgewiesen ist.
  [Nachweis zum WebDAV-Verhalten](../../../docs/development/verification.md#blocker-für-harden-office-lifecycle-and-ui-atomarer-löschschutz)
