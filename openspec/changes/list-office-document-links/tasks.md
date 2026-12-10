## 1. Lesende Datenabfragen

- [x] 1.1 Beitragsfundstellen mit Sichtbarkeitsprüfung und Pagination liefern.
- [x] 1.2 Eigene gespeicherte Office-Entwürfe zur Wiederaufnahme liefern.

## 2. Nachweise

- [x] 2.1 Zugriff, Fundstellen, Pagination und Entwurfsbindung in Request-Tests prüfen.
- [x] 2.2 OpenSpec strikt validieren und die neuen Request-Tests am Ziel-Core ausführen.

Am 9. Dezember 2026 bestanden 15 Request-Tests am Core `05445c3bf99`,
darunter die bestehende Suite für private Office-Entwürfe.

Am 10. Dezember 2026 bestanden Verzeichnis und Rückimport auf dem Ziel-Core
`05445c3bf99` und dem lokalen Core `e562694f3bb` mit je 30 Request-Tests.
Der Lauf deckt Linktexte, zitierte Oneboxes, Kategorie-Wechsel und
Fortsetzung nach einer leeren Entwurfsseite ab.
