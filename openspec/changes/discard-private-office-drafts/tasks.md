# Tasks

## 1. Voraussetzungen am Ziel-Stack belegen

- [x] 1.1 Auf Discourse `05445c3bf99` den bestätigten Verwerfvorgang von Speichern, Publizieren, bloßem Schließen und fehlgeschlagenem Löschen des Entwurfs unterscheiden. Falls dafür kein geeigneter Plugin-Hook verfügbar ist, die ausdrückliche Office-Aktion verwenden. Das Verhalten in Markdown und Rich Text prüfen.
- [x] 1.2 Auf einer isolierten Nextcloud-Testinstanz den exklusiven Entwurfsbereich belegen. Zugriff über geerbte oder bestehende Shares und andere Schreibpfade prüfen. Bei fehlendem Isolationsnachweis die automatische Löschung gesperrt lassen.

## 2. Vorgang und Zugriff absichern

- [x] 2.1 Die Bindung an Nutzer, Entwurfsinstanz und Nextcloud-Ziel sowie die dauerhaften Zustandsübergänge für private Vorbereitung, Freigabe und Bereinigung ergänzen. Altvorgänge weiter lesbar halten.
- [x] 2.2 Request- und Konkurrenztests für bestätigte Löschung, fremden Nutzer, abweichenden Entwurf, Nextcloud-Wechsel, wiederholte Befehle und gleichzeitige Freigabe ergänzen.
- [x] 2.3 Unbekannte PUT- und DELETE-Ausgänge einschließlich verspäteter Antworten nachstellen. Prüfen, dass ein unbestätigter Schreibvorgang nicht gelöscht, eine begonnene Bereinigung nicht freigegeben und bereits freigegebene Dateien erhalten werden.

## 3. Composer integrieren und abnehmen

- [x] 3.1 Privaten Entwurfsverweis, Vorabfreigabe und Publikation in beiden Editoren integrieren. Fehlgeschlagene Publikation, Entwurfswechsel, erneut eingegebenes Share-Passwort und Wiederholung ohne doppelte Freigabe abdecken.
- [x] 3.2 Mit synthetischen Dokumenten gegen echte lokale Nextcloud prüfen, dass ein bestätigter privater Abbruch die Datei entfernt, während Speichern, Wechseln und Abbrechen des Bestätigungsdialogs sie erhalten. Eine vorab geöffnete und in Collabora bearbeitete Datei muss erreichbar bleiben.
- [x] 3.3 Betriebsrunbook und Nutzerleitfaden um Einrichtung und Verhalten ergänzen. OpenSpec strikt validieren, die betroffenen Plugin-Tests am Ziel-Core ausführen und die Ergebnisse im Review-Plan dokumentieren.
