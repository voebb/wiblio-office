## Purpose

Die persönliche Dateiseite macht eigene veröffentlichte Office-Freigaben anhand ihrer sichtbaren Forumbeiträge wieder auffindbar.

## ADDED Requirements

### Requirement: Eigene Dateiseite in der Profilnavigation öffnen

Das Plugin SHALL angemeldeten Personen im eigenen Profil unter „Aktivität → Themen“ einen Button „Dateien“ direkt oberhalb der Themenliste anbieten. Ein Eintrag „Dateien“ direkt oberhalb von „Entwürfe“ im Profilbereich des Benutzermenüs SHALL dieselbe Seite öffnen.

#### Scenario: Die Person öffnet den Bereich über einen der beiden Links

- **WHEN** die angemeldete Person über der eigenen Themenliste „Dateien“ auswählt oder im Benutzermenü auf „Dateien“ klickt
- **THEN** öffnet sich die eigene Dateiseite unter „Aktivität“ und „Dateien“ ist als aktiver Bereich erkennbar

#### Scenario: Die Person betrachtet ein fremdes Profil

- **WHEN** eine angemeldete Person das Profil einer anderen Person betrachtet oder dessen Datei-Unterseite direkt aufruft
- **THEN** wird der Dateibutton für dieses Profil ausgeblendet und die Dateiliste dieses Profils bleibt gesperrt

### Requirement: Eigene sichtbare Office-Freigaben gruppiert anzeigen

Die Seite SHALL die eigenen veröffentlichten Freigaben aus aktuell sichtbaren Forumbeiträgen nach Freigabe gruppieren und in der Darstellung des Kategoriedialogs anzeigen. Sie SHALL den Dokumentnamen, das Erstellungsdatum, die letzte Aktivität im Forum und die Quellenbeiträge unterhalb der Dateidaten anzeigen. Eine Autoren- oder Freigabepersonenspalte entfällt in der persönlichen Ansicht.

#### Scenario: Dieselbe Freigabe steht in mehreren Beiträgen der Person

- **WHEN** eine Person dieselbe Freigabe in mehreren aktuell zugänglichen eigenen Beiträgen veröffentlicht hat
- **THEN** erscheint eine Dateizeile mit den Beitragslinks zu ihren sichtbaren Fundstellen und den daraus abgeleiteten Daten

#### Scenario: Ein Link liegt im Entwurf, in einem fremden Beitrag oder außerhalb der Leserechte

- **WHEN** eine Fundstelle aus einem Entwurf, aus einem fremden Beitrag, aus einem Zitat oder aus einem inzwischen gesperrten Thema stammt
- **THEN** liefert die persönliche Dateiabfrage keine Daten zu dieser Fundstelle

#### Scenario: Es folgen weitere Freigaben

- **WHEN** die persönliche Dateiliste mehr als eine Seite umfasst
- **THEN** lassen sich weitere Freigaben laden und jede Freigabe erscheint genau einmal
