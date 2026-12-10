## ADDED Requirements

### Requirement: Fundstellen veröffentlichter Office-Freigaben anzeigen

Das Plugin SHALL angemeldeten Personen paginierte Fundstellen aus eigenen
Beiträgen und aus Beiträgen einer zugänglichen Kategorie anbieten. Es SHALL
die aktuelle Sichtbarkeit serverseitig prüfen und als Ziel den konkreten
Discourse-Beitrag zurückgeben.

#### Scenario: Eine Antwort enthält einen Freigabelink

- **WHEN** eine sichtbare Antwort einen Freigabelink der konfigurierten
  Nextcloud enthält und die Person die betreffende Kategorie abfragt
- **THEN** enthält die Antwort die Fundstelle mit dem Link zur Antwort

#### Scenario: Die sichtbare Fundstelle hat einen eigenen Linktext

- **WHEN** der Beitrag die Freigabe mit einem eigenen Linktext anzeigt
- **THEN** enthält die Antwort den Linktext als optionale Bezeichnung

#### Scenario: Nur Zitat oder veralteter Index enthält den Link

- **WHEN** der Link im gerenderten Beitrag fehlt oder nur in einem Zitat steht
- **THEN** erscheint der Beitrag für diese Freigabe nicht in den Listen

#### Scenario: Ein Link liegt außerhalb der aktuellen Sichtbarkeit

- **WHEN** ein Beitrag oder seine Kategorie nicht gelesen werden darf oder
  das Thema nicht gelistet ist
- **THEN** liefert die Abfrage weder die Fundstelle noch den Freigabelink

### Requirement: Eigene gespeicherte Office-Entwürfe finden

Das Plugin SHALL eigene gespeicherte und weiterhin zugängliche Entwürfe mit
einem Office-Freigabelink oder einem zugehörigen aktiven privaten Office-Dokument
liefern. Es SHALL den Entwurfsschlüssel zur Wiederaufnahme bereitstellen.

#### Scenario: Ein privates Office-Dokument liegt in einem eigenen Entwurf

- **WHEN** der Entwurf einen Verweis auf eine aktive private Office-Datei
  enthält, deren Vorgang der Person und diesem Entwurf gehört
- **THEN** liefert die persönliche Entwurfsabfrage diesen Entwurf ohne
  Nextcloud-Speicherpfad oder privaten Office-Vorgangsschlüssel

#### Scenario: Der Entwurf gehört einer anderen Person

- **WHEN** eine Person ihre Office-Entwürfe abfragt
- **THEN** enthält die Antwort keine fremden Entwürfe
