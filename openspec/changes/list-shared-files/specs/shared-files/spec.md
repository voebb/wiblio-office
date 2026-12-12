## ADDED Requirements

### Requirement: Geteilte Dateien einheitlich benennen

Die beiden Listenansichten, der rechts ausgerichtete Profilbutton und der
Eintrag im User-Menü SHALL „Geteilte Dateien“ verwenden. Die letzte bekannte
Dateiendung SHALL im sichtbaren Dateinamen ausgeblendet werden. Der
Dateityp SHALL weiterhin das Symbol bestimmen.

#### Scenario: Die Person betrachtet eine Datei mit einem mehrteiligen Namen

- **WHEN** eine Datei namens `Plan.Q4.XLSX` in einer Ansicht erscheint
- **THEN** steht dort `Plan.Q4` mit dem Tabellensymbol

### Requirement: Nextcloud-Freigaben neben dem Dateinamen öffnen

Eine vorhandene Nextcloud-Freigabe SHALL unmittelbar nach ihrem Dateinamen
einen Link „Öffnen“ mit einem Pfeil nach außen erhalten. Der Link SHALL sich in
einem neuen Tab öffnen. Die Weiterleitung SHALL den Zugang zur sichtbaren
Fundstelle und die gültige Nextcloud-Origin erneut prüfen.

#### Scenario: Eine sichtbare Nextcloud-Datei wird geöffnet

- **WHEN** die angemeldete Person neben dem Dateinamen „Öffnen“ auswählt
- **THEN** öffnet sich die Freigabe in einem neuen Tab

#### Scenario: Die Fundstelle ist inzwischen nicht mehr sichtbar

- **WHEN** die Person einen früher verfügbaren Öffnen-Link nach dem Entfernen
  oder Sperren der Fundstelle erneut aufruft
- **THEN** liefert der Server 404 und keine Ziel-URL

### Requirement: Veröffentlichte Forum-Anhänge aufnehmen

Sichtbare, in Beiträgen hochgeladene DOCX-, XLSX-, PPTX- und PDF-Dateien
SHALL in beiden Listen mit einem dezenten Upload-Symbol neben dem Namen
erscheinen. Für den Forum-Anhang SHALL die Liste die Beitragsfundstellen
als Zugang anzeigen und den Öffnen-Link für Nextcloud auslassen.

#### Scenario: Forum-Anhänge sind in mehreren Beiträgen sichtbar

- **WHEN** derselbe Upload mehrfach in passenden Beiträgen vorkommt
- **THEN** steht er einmal mit seinen sichtbaren Fundstellen in der Liste

#### Scenario: Der einzige Beitrag ist geschützt oder unveröffentlicht

- **WHEN** der Beitrag ein Entwurf, eine private Nachricht, gelöscht oder
  für die angemeldete Person unsichtbar ist
- **THEN** erscheint der betreffende Anhang nicht über diese Fundstelle

#### Scenario: Gemischte Dateien füllen mehrere Seiten

- **WHEN** die Liste Nextcloud-Freigaben und Forum-Anhänge auf mehr als einer Seite enthält
- **THEN** lassen sich weitere Seiten laden und jede Datei erscheint genau einmal

#### Scenario: Eine Person betrachtet die persönliche Dateiliste

- **WHEN** sie ihre Liste unter „Aktivität“ öffnet
- **THEN** stammen alle Fundstellen aus ihren eigenen sichtbaren Beiträgen
