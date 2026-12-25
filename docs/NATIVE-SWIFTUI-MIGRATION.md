# Native iPhone-Migration – 15.11.2026

Der Eigentümer hat den SwiftUI-Plan ausdrücklich zur Umsetzung freigegeben. Diese Entscheidung ersetzt die frühere Beschränkung auf React-Oberflächen, nicht die lokale Fachlogik oder den Datenschutz. Das neue, vom Eigentümer gelieferte Gorilla-Bild ersetzt die Bordeaux-/Elfenbein-Marke. Originalquelle: `frontend/resources/red-fit-gorilla-original.jpg`.

| Bestand | Entscheidung | Schutz |
| --- | --- | --- |
| Trainingsstore, Import-IDs, native Dateispiegel | KEEP | dieselbe Capacitor-Laufzeit, geordnete Aktionen und bestätigte Dateischreibvorgänge |
| Workout-Satzaktionen, Supersatz-/Unilateral-/Timerregeln | KEEP | native Eingabe ruft dieselben gebundenen Aktionen wie die bestehende Workout-Ansicht auf |
| Übungsmedien und Qualitätsregeln | KEEP | keine Löschung, nur lokale Quellen; native Medienansicht |
| iPhone-Navigation und Hauptansichten | REWORK | SwiftUI, Systemglas, bestehende Funktionen weiterhin erreichbar |
| Ernährungsdatenbanken und ehemalige Kontonamensräume | KEEP | additive Erweiterungen, getrennte Sicherung |
| Prozedurale 3D-Bewegungen | REWORK | bestehende Posen als reproduzierbare RealityKit-Ressource |
| Root-PWA und Originalansichten | KEEP | Referenz und Kompatibilitätsansichten bis zur geprüften Parität |
| Bestehende Experimente | ARCHIVE-CANDIDATE | keine Löschungen in diesem Auftrag |

Die alte Installation `ch.opengym.app` wird nicht verändert. Die neue Identität bleibt `ch.redurbabat.redfit`. Datenübernahme ist eine explizite Dateiaktion mit Vorschau und Zusammenführung. Nutzerdaten, Signierungsdaten und unverschlüsselte IPAs bleiben lokal.

## Tatsächlich implementierter Zwischenstand

SwiftUI-Hauptnavigation und Ansichten für Heute, Trainingspläne, Satzbearbeitung, Verlauf, Übungssuche/-medien, Ernährung, Körper und lokale Sicherung verwenden eine einzige eingebettete Capacitor-Laufzeit. Die versionierte Brücke serialisiert Aktionen und bestätigt native Dateischreibvorgänge. Die Trainingsansicht ruft die bestehenden React-Satzaktionen auf. Native RealityKit-Posen werden aus dem vorhandenen prozeduralen Modell erzeugt; nicht zugeordnete Übungen behalten ihre Medien.

Ernährung erweitert die bestehenden lokalen Daten additiv um Wasser, Ziele und manuelle Einkaufspositionen. Lebensmittel, Mahlzeiten, Rezepte, Gekocht-Umrechnung und Wochenplanung sind nativ erreichbar. Ein Import zeigt zuerst eine Vorschau, sichert den vorhandenen Stand und führt zusammen.

Dies ist noch keine nachgewiesene vollständige native Funktionsparität: erweiterte Satzvorgaben, Supersätze, Programme, sämtliche Einstellungen und Medien-ZIP-Sicherungen bleiben über die ursprünglichen Werkzeuge erreichbar. Native Texte sind derzeit deutsch; vollständige Übernahme der Sprachwahl, Accessibility-/Abbruchprüfung aller Wege, echte Geräteleistung und signierter iPhone-Test stehen aus. Es liegen keine Messreihen für Startzeit, Speicher oder Bildrate vor.

Der schwarze Außenrahmen des neuen Logos wurde auf ausdrücklichen Wunsch entfernt. `resources/red-fit-gorilla-original.jpg` bleibt als unveränderte Quelle erhalten; `red-fit-gorilla-borderless.png` ist die bearbeitete quadratische Vorlage, `red-fit-master.png` der opake 1024-Pixel-Master. App-, Watch-, Web- und Alternativsymbole werden daraus erzeugt.

## Startseite im Referenz-Stil (15.11.2026)

Die SwiftUI-Startseite „Heute“ ist neu aufgebaut, mit dunklen Karten und Glas nur auf schwebenden Bedienelementen:
- Begrüßung und Wochenbalken
- Streak und Verlauf in der System-Toolbar
- Fortschrittsfoto mit Wochenziel in Prozent
- Wasserflasche und Mahlzeitenkarte
- Trainingsleiste mit den vorhandenen Übungsvorführungen

Die fünf System-Tabs bleiben. Die Daten stammen aus dem bestehenden Widget-Snapshot, damit Startseite und Widgets übereinstimmen.

## Gorilla-Szenen (25.12.2026, Branch `claude/gorilla-szenen`)

| Bereich | Entscheidung | Umsetzung |
| --- | --- | --- |
| Startseite mit Karten | KEEP | bleibt als Aussehen «Bisher» und automatisch bei Bedienungshilfen-Schriftgrössen |
| Startseite neu | REWORK | `REDFitScenes.swift`: vier bildschirmgrosse Szenen (Gorilla, Training, Wasser, Essen) mit denselben Daten und Aktionen |
| Satzpause | REWORK | `RFRestGorilla`: Grün steigt mit der Pause durch den Gorilla; `RFRestRing` bleibt für «Bisher» |
| Farben | REWORK | `REDFitLook.swift`: Gorilla-Grün (Standard), Tiefschwarz, Bisher; Auswahl unter Mehr > Darstellung |
| Übungsmedien | KEEP | werden ganz und unverändert gezeigt |

- `REDFitGorilla` ist der aus dem eigenen Markenbild freigestellte Gorilla, erzeugt mit `ios/ci/cut-gorilla.swift`.
- «Design: Dunkel» wirkt jetzt auch auf einem hellen iPhone: Das Fenster bekommt den Stil direkt, weil `preferredColorScheme` im eingebetteten UIKit-Container nicht ankam.
- Die Gewichtskurve beginnt nicht mehr bei 0.
