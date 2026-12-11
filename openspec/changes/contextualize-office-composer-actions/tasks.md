## 1. Composer-Aktionen

- [x] 1.1 Menüzugänge in beiden Editoren prüfen und gezielte Tests für private Entwürfe, Upload-Wiederholung und Ergebnisse bei Entwurfswechsel ergänzen.
- [x] 1.2 Kontextaktionen und Abschlussmeldung implementieren. Bestehende Referenz- und Zugriffsprüfungen wiederverwenden.

## 2. Abnahme

- [x] 2.1 Review-Leitfaden aktualisieren und die OpenSpec-Artefakte strikt validieren.
- [x] 2.2 Quellprüfung, Lint, Office-Tests und Browserprüfung der betroffenen Composer-Wege ausführen.
- [x] 2.3 Lokal in der VM als `enstef` committen und auf Wiblio Dev bereitstellen.

## Verifikation in der VM

- 72 Office-QUnit-Tests und 10 Chromium-Systemtests für die Office-Erstellung und Uploads bestanden. Die Tests bestätigen das Entfernen der Menüeinträge, die Aktionen am privaten Entwurf, die Wiederholung im Markdown- und Rich-Text-Editor sowie die Abschlussmeldung nach dem Schließen des Upload-Dialogs.
- Im aktiven Wiblio Dev bestätigte ein normales temporäres Konto die leere Menüansicht, die privaten Entwurfsaktionen und einen synthetischen Erfolgsfall nach Schließen des Erstellungsdialogs.
- 154 Tests im Dev-Build bestanden. Aktiv mit Office-Plugin `6d32f3a` und Core `3b41cb1b`.
