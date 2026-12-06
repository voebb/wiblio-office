# Proposal

## Why

Die Vorlagenerstellung legt schon im Composer eine Nextcloud-Datei samt
Bearbeitungsfreigabe an. Beim Verwerfen bleibt die Datei liegen. Ein
bereits ausgegebener Link kann jedoch außerhalb des Entwurfs benutzt
werden, und Nextcloud garantiert beim geprüften WebDAV-DELETE keinen
atomaren Schutz vor zwischenzeitlichen Änderungen.

## What Changes

- Vorlagendokumente bleiben bis zur Freigabe in einem ausschließlich vom
  Plugin beschriebenen und für Dritte unzugänglichen Entwurfsbereich.
  Sie lassen sich nach ausdrücklichem Verwerfen bereinigen.
- Wer vor dem Posten in Collabora arbeiten will, kann die Freigabe
  ausdrücklich vorziehen. Der Dialog erklärt vorher, dass die Datei dann
  beim Verwerfen erhalten bleibt.
- Bei der Veröffentlichung wird die Freigabe angefordert und der
  Entwurfsverweis durch den Nextcloud-Link ersetzt. Ab dem Beginn dieser
  Freigabe bleibt die Datei auch bei einer unklaren Antwort erhalten.
- Der Umfang umfasst neue Vorlagendokumente aus dem Composer.
  Bestehende Freigaben, Upload-Übertragungen, Rückimporte und eine
  rückwirkende Bereinigung liegen außerhalb dieses Changes.

## Capabilities

### New Capabilities

### Modified Capabilities

- `office-composer` erhält die Vorbereitung einer Vorlage, die bewusste
  Freigabe zur Vorabbearbeitung und die bestätigte Entwurfsbereinigung.
- `office-storage-operations` erhält die nachweisbare Bindung privater
  Dateien sowie die Absicherung gegen gleichzeitige Freigabe und Löschung.

## Impact

Der Vorschlag betrifft den Composer, das Vorgangsjournal und den
Nextcloud-Speicheradapter. Eine Implementierung setzt einen überprüfbar
privaten Entwurfsbereich und ein eindeutiges Verwerfsignal voraus.
Die technische Abnahme erfolgt auf Discourse 2026.10.0 und einer
isolierten Nextcloud-Testinstanz.
