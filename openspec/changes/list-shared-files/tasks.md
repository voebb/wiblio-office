## 1. Gemeinsame Dateiauswahl

- [x] 1.1 Request-Tests für alle vier Upload-Formate, gemischte Seiten und Rechte ergänzen und ausführen.
- [x] 1.2 Dateiauswahl, Gruppierung und stabilen Cursor in
  `lib/discourse_nextcloud_office/document_links.rb` ergänzen. Dieselbe
  Sichtbarkeitsabfrage auf beide Quellen anwenden.
- [x] 1.3 Request-Tests für gültiges Öffnen und inzwischen entfernte oder
  gesperrte Fundstellen ergänzen. Den Pfad in `config/routes.rb` und
  `app/controllers/discourse_nextcloud_office/document_links_controller.rb`
  anbinden. Direkte Ziel-URLs in der Liste vermeiden.

## 2. Gemeinsame Darstellung

- [x] 2.1 Beschriftungen in `config/locales/client.de.yml` und
  `config/locales/client.en.yml` aktualisieren.
- [x] 2.2 In `assets/javascripts/discourse/components/office-documents-list.gjs`
  Dateiendungen aus der Anzeige entfernen, den Öffnen-Link am Namen einbauen
  und Forum-Anhänge durch ein dezentes Upload-Symbol markieren.
- [ ] 2.3 Funktion und Position bei Desktop- und Mobilbreite prüfen. Beide
  Listen, beide Profileinstiege sowie die unterschiedlichen Dateiquellen
  abdecken.

## 3. Abnahme

- [ ] 3.1 Strikte OpenSpec-Prüfung, gezielte Request-Tests und Dev-Build ausführen.
- [ ] 3.2 In Wiblio Dev mit synthetischen Freigaben und mit dem vorhandenen
  PDF-Testthema prüfen. Sichtbarkeit mit einer normalen und einer berechtigten
  Testperson abdecken.
