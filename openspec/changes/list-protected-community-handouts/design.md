## Context

Wiblio speichert Beilagen pro Community und Beitrag. Office berücksichtigt bislang nur Uploads und Nextcloud.

## Goals / Non-Goals

Metadaten korrekt einordnen, vorhandene Optik und Beitragslinks verwenden. Keine Kopie, keine neue Downloadroute.

## Decisions

Nur aktive Wiblio-Integration berücksichtigen. Freigabe und Kategorie anhand des tatsächlichen Beitrags prüfen. Nur sichtbare aktuelle Links auswerten. Eigene Referenz und stabiler Platz in der Sortierung. Keine Datei im JSON.

## Risks / Trade-offs

Fremde Kategorien oder alte Links könnten Informationen preisgeben. Zugriff nur nach Prüfung des Beitrags und der privaten Community, Tests mit und ohne Mitgliedschaft.

## Migration Plan

Isolierte Probe, Prüfung auf Dev und Team. Bei Fehler vorherigen Pluginstand wieder aktivieren.

## Quellen und Freigabe

Am 15. Dezember 2026 für Dev und nach Prüfung für Team freigegeben. Geprüft wurden der [Plugin-Leitfaden](https://meta.discourse.org/t/beginners-guide-to-creating-discourse-plugins/30515), das [offizielle Skeleton](https://github.com/discourse/discourse-plugin-skeleton) und der eingesetzte Core `3b41cb1b3c1e8701bc9cb152a8112a02a86b1513` mit `app/models/plugin_store.rb` und `app/models/plugin_store_row.rb`. Die optionale Schnittstelle ist `ZlbCommunity::CommunityHandout.read` in Wiblio `23a2ff6d3565`. Der Schlüsselindex dient nur zur Vorauswahl. Der Leseweg prüft den Zugriff für jede Datei und liefert maximal 512 KiB. Der Adapter nutzt nur den Namen. Bei einem Ausbau auf Massenuploads wäre ein eigener Metadatenindex sinnvoll.
