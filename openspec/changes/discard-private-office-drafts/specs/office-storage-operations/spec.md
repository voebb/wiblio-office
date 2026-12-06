## ADDED Requirements

### Requirement: Bereinigung ist an eine private Vorlagendatei gebunden

Der Server MUST einen Löschauftrag an den berechtigten Nutzer, seinen
Entwurf, den Vorlagenvorgang und das konfigurierte Nextcloud-Ziel binden.
Er MUST den gespeicherten Dateipfad serverseitig auflösen und die
Datei ausschließlich im nachweislich privaten Entwurfsbereich löschen.

#### Scenario: Private Datei aus einem abgeschlossenen Upload

- **WHEN** ein berechtigter Nutzer eine eindeutig gebundene private Vorlage mit bestätigtem Upload verwirft
- **THEN** wird genau diese Datei gelöscht und das Ergebnis festgehalten
- **AND** die Wiederholung der Bereinigungsanfrage löscht keine weitere Datei

#### Scenario: Schreib- oder Löschvorgang mit unklarem Ausgang

- **WHEN** ein Upload oder eine Bereinigung ein unbestätigtes Ergebnis liefert
- **THEN** meldet das Plugin erst nach Prüfung der gebundenen Datei einen bestätigten Abschluss
- **AND** ein ausstehender Schreibvorgang, zweifelhafte Bindung oder ein geändertes Nextcloud-Ziel führt zu keinem Löschauftrag

### Requirement: Freigabe und automatische Löschung schließen sich aus

Der Server MUST die automatische Löschung ab dem ersten Freigabeversuch
dauerhaft ausschließen. Nach Beginn einer bestätigten Bereinigung darf
er den Vorgang weder freigeben noch die Datei neu erzeugen.

#### Scenario: Freigabe überschneidet sich mit Verwerfen

- **WHEN** Freigabe und Verwerfen für dieselbe Vorlage gleichzeitig angefordert werden
- **THEN** wird genau einer der Zustandsübergänge bestätigt
- **AND** der Freigabepfad führt zu keiner automatischen Löschung und der Löschpfad zu keiner Freigabe

#### Scenario: Ausgegebene Freigabe oder Altvorgang

- **WHEN** ein Vorgang bereits einen Freigabeversuch hatte oder aus dem früheren Ablauf stammt
- **THEN** bleiben Datei und etwaige Freigaben erhalten
