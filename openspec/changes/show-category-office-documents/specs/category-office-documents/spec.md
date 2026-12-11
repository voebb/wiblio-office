## ADDED Requirements

### Requirement: Freigaben in der Kategorienavigation anzeigen

Das Plugin SHALL angemeldeten Personen einen Dokument-Button in der
Kategorienavigation anbieten. Der Dialog SHALL ausschließlich sichtbare
Fundstellen aus der gewählten Kategorie und den gegebenenfalls eingeblendeten
Unterkategorien anzeigen.

#### Scenario: Die Person wechselt den Unterkategorienfilter

- **WHEN** die Person die Unterkategorien in der Themenliste ein- oder ausblendet und den Dialog öffnet
- **THEN** folgt die Dokumentauswahl demselben Filter und jeder Beitragslink
  zeigt die Kategorie der sichtbaren Fundstelle

#### Scenario: Dieselbe Freigabe wurde in mehreren Beiträgen geteilt

- **WHEN** mehr als ein sichtbarer Beitrag derselben Kategorie einen Link zur
  selben Nextcloud-Freigabe enthält
- **THEN** zeigt der Dialog eine Zeile mit allen Fundstellen, dem ältesten
  Beitragsdatum und einem Avatar pro teilender Person

#### Scenario: Eine Fundstelle ist eine Antwort

- **WHEN** die Person einen Beitragslink aus der Liste öffnet
- **THEN** führt der Link zum konkreten Beitrag oder zur konkreten Antwort

#### Scenario: Das Dokument wurde außerhalb von Discourse geöffnet

- **WHEN** ein öffentliches Dokument in Nextcloud geöffnet wird
- **THEN** zeigt die Spalte „Aktivität im Forum“ weiterhin die letzte
  Aktivität der sichtbaren Fundstellen in Discourse
