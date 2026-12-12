## Context

Kategorien-Modal und Profil verwenden `OfficeDocumentsList` und die
gruppierten Methoden in `DocumentLinks`. Freigaben werden aus
`TopicLink` und dem gerenderten sichtbaren Beitrag ermittelt. Discourse
speichert Dateien aus veröffentlichten Beiträgen in `Upload` und die
Beitragszuordnung in `UploadReference`.

Quellen am 12. Dezember 2026 geprüft. Die aktive Core-Revision
`3b41cb1b3c1e8701bc9cb152a8112a02a86b1513` enthält `UploadReference`,
`Guardian#can_see_upload?` und die Discourse-Icons `upload` und
`up-right-from-square`.
[Discourse Secure Uploads](https://meta.discourse.org/t/secure-uploads/140017)
beschreibt die Rechte des Beitrags, der einen geschützten Upload kontrolliert.
Der [Upstream-Upload-Controller](https://github.com/discourse/discourse/blob/main/app/controllers/uploads_controller.rb)
bestätigt die Prüfung beim normalen Download.

## Goals / Non-Goals

**Goals**

- Dateityp und Speicherort direkt am angezeigten Namen erkennbar machen.
- Eine Liste mit gemeinsamen Seiten und Quellenlinks pro Datei anbieten.
- Sichtbarkeit und Authentifizierung sowohl bei der Liste als auch beim Öffnen prüfen.

**Non-Goals**

- Speicherung, Austausch, Freigabe und Bearbeitung behalten ihre bestehenden Abläufe.
- Der normale PDF-Viewer bleibt über die Beitragsfundstelle erreichbar.

## Decisions

1. Beide Ansichten verwenden dieselbe Auswahl sichtbarer veröffentlichter
   Beiträge. Das Profil beschränkt die Auswahl auf eigene Beiträge. Die
   Kategorie berücksichtigt den bestehenden Unterkategorienfilter. Die
   Upload-Auswahl prüft die Discourse-Rechte für geschützte Dateien und
   berücksichtigt reguläre Anhangsreferenzen der sichtbaren Beiträge.
2. Nextcloud-Referenzen bleiben nach Freigabe gruppiert. Forum-Anhänge werden
   nach Upload gruppiert. Die Seitengrenze bezieht sich auf die Sortierung der
   gruppierten Dateien nach ihrer neuesten sichtbaren Beitragsfundstelle und
   einem eindeutigen Tie-Breaker. Jede Zeile behält ihre sichtbaren Fundstellen.
3. Zeilen liefern einen Typ für das Icon und die Herkunft. Eine bekannte
   Datei-Endung wird ausschließlich am Ende des Anzeigenamens entfernt.
   Ein unbekannter oder beschrifteter Name kann stehen bleiben.
4. Eine Nextcloud-Zeile liefert einen forumseitigen Öffnen-Pfad zu einer
   verifizierten Fundstelle. Beim Aufruf prüft der Server den aktuellen
   Beitrag, die noch vorhandene Freigabe im gerenderten Beitrag und die
   konfigurierte HTTPS-Origin. Der Server leitet bei Erfolg zu dieser
   Freigabe weiter. Der Link öffnet einen neuen Tab ohne Referer und
   ohne Zugriff auf das öffnende Fenster.
5. „Öffnen“ mit `up-right-from-square` steht inline nach dem Dateinamen. Der
   Link kann bei schmaler Ansicht innerhalb der Namenszelle umbrechen.
   Für Forum-Anhänge steht dort ein dezentes `upload`-Symbol mit zugänglicher
   Kennzeichnung als Forum-Anhang. Die vorhandenen Fundstellen bleiben darunter.

## Risks / Trade-offs

- Die Freigabe kann seit der Listenabfrage entfernt oder der Beitrag gesperrt
  worden sein. Der Öffnen-Pfad prüft das beim Klick erneut und liefert dann 404.
- Das Gruppieren beider Quellen kann bei der Seitengrenze doppelte Dateien
  erzeugen. Die Reihenfolge verwendet einen eindeutigen Dateischlüssel,
  die Tests prüfen die gemischte zweite Seite.
- Lange Dateinamen brauchen einen Zeilenumbruch auf Mobilgeräten. Der
  Dateiname und der Link bleiben in derselben Namenszelle.
