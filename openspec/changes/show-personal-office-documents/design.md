## Context

`DocumentLinks#published` findet eigene Freigaben. Der Kategoriedialog ergänzt Dateinamen aus sichtbaren Linktexten und Vorschauen, gruppiert Fundstellen und setzt Discourse-Kategorie-Badges ein. Die persönliche Ansicht kann diese Abfrage und Darstellung wiederverwenden.

Geprüft am 11. Dezember 2026 gegen den aktiven Dev-Core `74b316cb5116c270abbc43306b52beb558dedfa8`. `artifact-shares-route-map.js` des Core-Plugins `discourse-ai` belegt eine Unterroute von `user.userActivity`. `templates/user-activity.gjs` bietet den Wrapper `user-activity-navigation-wrapper` mit einer dokumentierten Position nach der Navigation. `addQuickAccessProfileItem` hängt Menüeinträge vor „Abmelden“ ein. Der Core erhält einen gezielten Outlet für den Menülink vor „Entwürfe“. [Discourse-Dokumentation zu Plugin-Outlets](https://meta.discourse.org/t/using-plugin-outlet-connectors-from-a-theme-or-plugin/32727)

## Goals / Non-Goals

- Eine persönliche Leseseite für die eigenen veröffentlichten Office-Freigaben.
- Native Navigation und dieselbe Darstellung der Dateidaten und Quellen wie im Kategoriedialog.
- Maßgeblich sind sichtbare Discourse-Beiträge. Dateisynchronisation und Öffnungsstatistiken gehören zur Nextcloud-Seite.

## Decisions

- Eine Unterroute unter `userActivity` lädt die Dateiliste ausschließlich im eigenen Profil. Der sitzungsgebundene Leseendpunkt leitet die Person aus `current_user` ab. `DocumentLinks` filtert nach Autor und prüft jede aktuelle Fundstelle mit `Guardian`. Die Antwort enthält Beitragspfade und keine Freigabe-URLs.
- Die Gruppierung, Dateinamen und Pagination des Kategoriedialogs dienen beiden Oberflächen. Eine gemeinsame Tabellenkomponente rendert Dateiname, Datumsangaben und Quellenzeilen. Die persönliche Seite spart die Freigabeperson aus, weil jede Fundstelle aus einem eigenen Beitrag stammt.
- Der Button nutzt `api.renderAfterWrapperOutlet` im bestehenden Profil-Wrapper. Die Komponente prüft die Themenroute und das eigene Profil. Der eigene lokale Core-Commit ergänzt einen generischen Outlet unmittelbar vor „Entwürfe“. Beide Links nutzen `LinkTo`.
- Der Link im Benutzermenü folgt der nativen Tab- und Vorlesereihenfolge.

## Risks / Trade-offs

- Der Menü-Outlet gehört zur linearen lokalen Core-Patchfolge. Ein Core-Upgrade prüft die Position und die native Menüinteraktion erneut.
- Wie im Kategoriedialog basiert der Name bei unbeschrifteten Links auf der verfügbaren Vorschau. Die Daten stammen aus den jeweiligen Forumbeiträgen.
