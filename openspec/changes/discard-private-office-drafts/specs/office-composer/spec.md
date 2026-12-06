## ADDED Requirements

### Requirement: Vorlagendokumente bleiben bis zur Freigabe Entwürfe

Der Composer MUST neue Vorlagendokumente als private Entwürfe vorbereiten.
Eine Freigabe SHALL bei der Veröffentlichung oder auf ausdrücklichen
Wunsch zur Vorabbearbeitung angefordert werden.

#### Scenario: Vorlage erfolgreich vorbereitet

- **WHEN** eine Vorlage im Composer erfolgreich vorbereitet wird
- **THEN** enthält der Entwurf einen Verweis auf die private Datei und noch keinen öffentlich nutzbaren Share-Link

#### Scenario: Vor dem Posten in Collabora öffnen

- **WHEN** der Nutzer die Vorabfreigabe bestätigt
- **THEN** kann er über den ausgegebenen Link in Collabora arbeiten
- **AND** zuvor erklärt der Composer, dass die Datei beim späteren Verwerfen erhalten bleibt

#### Scenario: Entwurf veröffentlichen

- **WHEN** der Nutzer einen Beitrag mit einem privaten Vorlagendokument veröffentlicht
- **THEN** ersetzt der Composer den Entwurfsverweis durch den bestätigten Nextcloud-Link
- **AND** bei unklarer Freigabe kann derselbe Vorgang wiederaufgenommen werden, ohne einen unveröffentlichten Verweis zu posten

### Requirement: Nur ausdrückliches Verwerfen fordert Bereinigung an

Der Composer MUST vor einer Bereinigungsanfrage den Verwerfvorgang für
den zugehörigen Office-Entwurf bestätigen lassen.

#### Scenario: Private Vorlage wird verworfen

- **WHEN** der Nutzer die private Vorlage oder ihren Entwurf ausdrücklich verwirft
- **THEN** fordert der Composer die Bereinigung genau des gebundenen Vorgangs an

#### Scenario: Composer wird gespeichert, geschlossen oder gewechselt

- **WHEN** der Nutzer den Entwurf behält, speichert, wechselt oder die Verwerfabfrage abbricht
- **THEN** löst das Plugin keine Dateibereinigung aus
