## Context

Die vorhandene Dokumentliste gruppiert Freigaben und Anhänge anhand ihrer Referenz. Die Box braucht zunächst nur die Zahl.

## Goals / Non-Goals

Die Anzeige verwendet dieselben Sichtbarkeitsregeln wie die einzelne Kategorie. Rechte an Nextcloud-Dateien und die Ordnerstruktur bleiben unverändert.

## Decisions

GET auf `categories/:category_id/document-counts` verwendet dieselbe Prüfung der Sitzung, Konfiguration und Kategorie wie die Office-Liste. Die Datenbank beschränkt die Beiträge auf sichtbare direkte Unterkategorien. Die gemeinsame Referenzprüfung zählt jede Datei einmal pro Kategorie. Die Antwort enthält nur Zahlen. Die Box lädt die Fundstellen erst bei Bedarf seitenweise nach.

## Risks / Trade-offs

Die Abfrage durchläuft die sichtbaren Verweise einmal. Bei vielen Dokumenten bleiben Laufzeit und Speicherbedarf relevant. Ein Fehler muss von einer leeren Liste unterscheidbar bleiben. Die genaue Liste kann sich nach der Zählung ändern.

## Migration Plan

Office und Wiblio gemeinsam bereitstellen. Rückkehr zum vorherigen Stand über die bestehende Dev-Version.
