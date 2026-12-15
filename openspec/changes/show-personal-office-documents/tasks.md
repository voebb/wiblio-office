## Umstellung am 15. Dezember 2026

- [x] Den Menüeintrag über die Plugin-API vor „Abmelden“ einfügen. Die folgenden Abschnitte dokumentieren die ursprüngliche Umsetzung.
- [x] Auf dem unveränderten Discourse-Stand `d89a9f5c` beide Schalterstellungen im Browser testen.

## 1. Eigene Freigaben abrufen

- [x] 1.1 Request-Test für eigene sichtbare Freigaben, ausgeschlossene Fundstellen, Gruppierung und Seitenwechsel schreiben und zunächst fehlschlagen lassen.
- [x] 1.2 Bestehende Gruppierung für die persönliche Abfrage wiederverwenden und den neuen sitzungsgebundenen Endpunkt testen.

## 2. Profil und Benutzermenü

- [x] 2.1 Den Menü-Outlet im separaten Core-Worktree ergänzen und die Änderung mit den vorhandenen Dev-Core-Patches testen.
- [x] 2.2 Native Aktivitätsroute, Button über der Themenliste sowie Menülink aufbauen. Sichtbarkeit im eigenen und fremden Profil prüfen.
- [x] 2.3 Die gemeinsame Dokumententabelle platzieren. Ladezustand, leere Liste, Fehler und Nachladen in der Profilansicht prüfen.

## 3. Abnahme in der VM

- [x] 3.1 OpenSpec strikt validieren, Lint ausführen und Request-Tests für persönliche Liste und Kategoriedialog prüfen.
- [x] 3.2 Beide Einstiege mit einem normalen Testkonto im Browser prüfen. Reihenfolge, direkter Aufruf, mobile Darstellung, Beitragslinks und Zugriff bei fremdem Profil verifizieren.
- [x] 3.3 Core- und Plugin-Änderungen in der VM als `enstef` committen. Dev aus den gepinnten Revisionen bauen und die Abnahme dort wiederholen.

## Verifikation am 11. Dezember 2026

- 18 Request-Tests für die persönliche Übersicht und den Kategoriedialog sowie 310 Tests des Dev-Builds bestanden.
- Im Browser öffneten der Button über der eigenen Themenliste und der Eintrag unmittelbar vor „Entwürfe“ dieselbe Dateiliste. Ein Testdokument hatte zwei eigene Fundstellen in einer Zeile. Der direkte Aufruf eines fremden Profils führte zu dessen Themen.
- Chromium prüfte auch den Leerzustand, die Darstellung bei 320 CSS-Pixeln, Beitragslinks, die unveränderte Spaltenzahl im Kategoriedialog sowie Laden, Fehler, Wiederholung und Nachladen mit simulierten Antworten.
- Aktiv auf Dev mit Core `3b41cb1b` und Office-Plugin `4e9ef74`.
