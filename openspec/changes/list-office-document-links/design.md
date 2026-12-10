## Context

Core erfasst Links und Oneboxes als `TopicLink` beim Anlegen und Bearbeiten
von Beiträgen. Entwürfe liegen separat im Discourse-Entwurfsbestand und
enthalten entweder einen Freigabelink oder einen privaten Office-Verweis.
Der Discourse-Composer kann einen Entwurf über seinen Schlüssel laden.

Quellenabgleich am 9. Dezember 2026 mit Core `05445c3bf99` und dem lokalen
Core `e562694f3bb`: `TopicLink.extract_from`, `Draft.stream`,
`Guardian#can_see_post?` und `Guardian#can_see_category?` sowie der
[offizielle Plugin-Leitfaden](https://meta.discourse.org/t/developing-discourse-plugins-part-1-create-a-basic-plugin/30515).

## Goals / Non-Goals

- Bestehende Beiträge ohne Datenmigration auffindbar machen.
- Gespeicherte private Office-Entwürfe und Entwürfe mit Freigabelinks finden.
- Linkziele zu Discourse und aktuelle Discourse-Leserechte verwenden.
- Oberflächen und dauerhafte Aufzeichnung nie gespeicherter Freigaben sind
  außerhalb dieses Changes.

## Decisions

- `GET /nextcloud-office/document-links.json` liest eigene Beiträge.
  `GET /nextcloud-office/categories/:category_id/document-links.json` liest
  Beiträge in genau dieser Kategorie. Beide liefern `documents` und
  `next_before`, wenn weitere Linkkandidaten folgen. Gleichwertige Share-URLs
  liefern denselben `reference_id`, damit die Ansicht Fundstellen gruppieren
  kann. Der aktuelle gerenderte Beitrag bestätigt die Fundstelle und liefert
  `link_label`, wenn ein eigener sichtbarer Linktext vorliegt. Bei nackten
  URLs oder Oneboxes bleibt `link_label` leer und der Beitragstitel steht
  als Rückfall bereit. Die Abfrage liefert keine Nextcloud-URL.
- `GET /nextcloud-office/draft-document-links.json` liest die eigenen
  gespeicherten Entwürfe mit `Draft.stream`. Die Antwort liefert `drafts`
  und `next_offset`. Jede Seite prüft eine begrenzte Menge Kandidaten. Eine
  Seite ohne Treffer kann eine Fortsetzung haben. Eine UI kann den Entwurf
  über den Core-Draft-Abruf und Composer anhand des Schlüssels öffnen.
- Die Abfragen laufen unter der bestehenden Plugin-Sitzungsgrenze. Beide
  Beitragslisten verwenden gelistete Themen und reguläre sichtbare Beiträge.
  Private Nachrichten und geteilte Entwürfe sind ausgeschlossen. Die
  Kategorieansicht prüft den Kategoriezugriff und jede Fundstelle serverseitig.

## Risks / Trade-offs

- Eine gültig geformte Freigabe auf dem konfigurierten Host belegt weder
  den Dateityp noch die aktuelle Erreichbarkeit in Nextcloud.
- Ein entfernter Beitragslink fällt aus dem Verzeichnis, auch wenn der
  Linkindex noch einen Eintrag enthält. Einen Verlauf früherer Freigaben
  bildet dies nicht ab.
