## 1. Kategoriedialog

- [x] 1.1 Kategorieabfrage nach Freigabe gruppieren und ganze Freigaben paginieren.
- [x] 1.2 Dokument-Button, Dialog und zweisprachige Beschriftungen ergänzen.
- [x] 1.3 Request-Tests, Browserprüfung und OpenSpec-Validierung durchführen.

Am 11. Dezember 2026 bestanden je zwölf Request-Tests auf Core `05445c3bf99`
und `e562694f3bb`. Chromium prüfte den Button direkt neben „Neues Thema“,
die Beitragslinks und den Dialog auf Desktop und Mobilgeräten mit Foundation
und Wiblio.

Nach Einbindung des Unterkategorienfilters bestanden je 13 Request-Tests auf
beiden Core-Ständen. Die Foundation-Browserprobe bestätigte die Parameter für
`/all` und `/none` sowie die Kategorie-Badges. Die lokale Wiblio-Vorschau
meldete bei deaktiviertem `zlb_community_enabled` einen fehlenden
Sidebar-Initializer.
