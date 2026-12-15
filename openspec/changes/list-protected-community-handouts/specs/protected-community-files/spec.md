## ADDED Requirements

### Requirement: Sichtbare private Beilagen
Die Dateiliste SHALL geschützte Wiblio-Beilagen nur für leseberechtigte Personen mit aktueller Beitragsfundstelle zählen und anzeigen.

#### Scenario: PDF und DOCX einer Community
- **WHEN** ein Mitglied die übergeordnete Kategorie einschließlich ihrer Unterkategorien aufruft
- **THEN** erscheinen die sichtbaren Beilagen je einmal mit Dateityp, Autor und Beitragslink

#### Scenario: Widerruf oder entfernter Link
- **WHEN** die Berechtigung oder die aktuelle Fundstelle fehlt
- **THEN** fehlen Dateiname, Link und Zählerbeitrag

#### Scenario: Ohne Wiblio
- **WHEN** die optionale Integration fehlt
- **THEN** bleiben bisherige Anhänge und Nextcloud-Freigaben unverändert
