## Purpose

Die Office-Aktionen erscheinen dort, wo im aktuellen Entwurf eine Entscheidung oder Wiederaufnahme erforderlich ist.

## ADDED Requirements

### Requirement: Office-Entwürfe und Uploads im Composer kontextbezogen bearbeiten

Das Plugin SHALL die Aktionen für private Office-Dateien am aktuellen autorisierten Entwurf und die Auswahl wiederholbarer oder offener Uploads am zugehörigen aktiven Composer anzeigen.

#### Scenario: Ein normaler Entwurf enthält keine offenen Office-Vorgänge

- **WHEN** eine Person einen Entwurf ohne private Office-Datei oder offenen Office-Upload öffnet
- **THEN** zeigt der Composer die verfügbaren Office-Vorlagen im Menü an und lässt die Entwurfs- und Uploadaktionen aus

#### Scenario: Eine private Office-Datei steht im aktiven Entwurf

- **WHEN** ein erlaubter aktueller Entwurf eine private Office-Referenz enthält
- **THEN** bietet der Composer dort die vorherige Freigabe und das bestätigte Löschen über den bestehenden Dialog an

#### Scenario: Eine Übertragung kann nach dem Schließen des Dialogs fortgesetzt werden

- **WHEN** ein Office-Anhang im ursprünglichen Entwurf immer noch sicher erkannt wird und eine Übertragung offen ist
- **THEN** ermöglicht der Composer die Wiederaufnahme mit demselben Vorgangsschlüssel

### Requirement: Bestätigtes Office-Ergebnis bei Entwurfswechsel erreichen

Das Plugin SHALL ein erfolgreich erstelltes oder kopiertes Dokument als direkt erreichbaren Link am Abschluss melden, wenn eine sichere Einfügung ausbleibt.

#### Scenario: Der Composer wechselte vor Abschluss den Entwurf

- **WHEN** nach einem Wechsel, Schließen oder Entfernen der ursprünglichen Referenz ein bestätigter öffentlicher Share-Link zurückkommt
- **THEN** erscheint eine manuell schließbare Abschlussmeldung mit dem Dateinamen und Aktionen zum Öffnen und Kopieren des Links
- **AND** der andere Entwurf bleibt von der Einfügung unberührt
