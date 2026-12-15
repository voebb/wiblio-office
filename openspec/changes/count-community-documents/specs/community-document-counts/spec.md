## ADDED Requirements

### Requirement: Sichtbare Dokumente je Unterkategorie
The endpoint SHALL count each visible share or supported upload once per direct subcategory under the same visibility rules as the single-category Office list.

#### Scenario: Dieselbe Freigabe und ein PDF
- **WHEN** eine sichtbare Unterkategorie zwei Beiträge mit derselben Freigabe und einem PDF-Anhang enthält
- **THEN** beträgt die Anzahl zwei

#### Scenario: Private Unterkategorie und Hauptforum
- **WHEN** ein Mitglied Dokumente nur im Hauptforum und in einer für dieses Mitglied gesperrten Unterkategorie hat
- **THEN** enthält die Antwort keine Zähler für diese beiden Kategorien

#### Scenario: Dieselbe Datei in zwei Kategorien
- **WHEN** dieselbe Datei in zwei sichtbaren Unterkategorien veröffentlicht ist
- **THEN** zählt sie in beiden Kategorien je einmal
