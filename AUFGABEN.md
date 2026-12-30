# AUFGABEN.md — RED Fit

> **Aktualisierung 09.11.2026:** Höchste Priorität: bestehende originale openGym-iPhone-App als **RED Fit** rebranden und verifiziert bauen. Dies ist eine **Weiterentwicklung von openGym**, kein neuer RED-Fit-PWA-Aufbau. 21'977 Originaldateien sind komplett im Repo. Siehe [docs/OPEN-GYM-IS-RED-FIT.md](docs/OPEN-GYM-IS-RED-FIT.md). Die nachfolgenden Phasenlisten beschreiben zum Teil das Legacy-Projekt und sind nicht der aktuelle iPhone-Masterplan.

## PHASE 0 — Quellenanalyse und Konsolidierung ✅ ABGESCHLOSSEN

### 0.1 Archive sichern ✅
- [x] Originale bleiben unverändert in `Redurbabat/gym-essen`
- [x] 53 Teile → 20 Archive zusammengesetzt (`cat *.zip.* > *.zip`)
- [x] Integrität geprüft (`unzip -t`: 20/20 OK)
- [x] SHA256-Prüfsummen dokumentiert (`docs/phase0/audits/ARCHIVE-INTEGRITY.md`)

### 0.2 Projekte rekonstruieren ✅
- [x] alle 20 Projekte entpackt (615 MB, 21.334 Dateien)

### 0.3 Inventarisieren ✅
- [x] Stack, Source Roots, Datenmodelle, Storage, Features je Projekt
- [x] Audits: `docs/phase0/audits/` (Einzel-Audits + Sammel-Audits + BABAT-RED)
- [x] KEEP/PARTIAL/REFERENCE/DROP vergeben (Workout Tracker → DROP)

### 0.4 Bereinigung ✅
- [x] Kein Build-Artefakt, kein node_modules, kein Secret ins Repo übernommen
- [x] Entscheidung Eigenständigkeit: **kein fremder Code im Repo** — nur destilliertes
      Wissen in Reports; einzige Code-Basis ist eigener BABAT-RED-Extrakt (`sources/own/`)

### 0.5 Source Matrix ✅
- [x] `docs/phase0/SOURCE-MATRIX.md` vollständig
- [x] beste Quelle je Fachbereich: `docs/phase0/FINAL-SOURCE-SELECTION.md`

### 0.6 Architektur ✅
- [x] Zielstack fixiert (TS/React/Vite/Dexie/Zod/Lucide/CSS/vite-plugin-pwa/Vitest)
- [x] Datenmodell: `docs/phase0/FINAL-DATA-MODEL.md`
- [x] Storage-Schema: 14 Dexie-Stores + Indizes
- [x] Backup-Format: `red-fit-backup` v1
- [x] Routen: `docs/phase0/FINAL-ROUTES.md`
- [x] Reihenfolge: `docs/phase0/IMPLEMENTATION-ORDER.md`

### 0.7 Themenberichte ✅
- [x] REPORT-WORKOUT · REPORT-NUTRITION · REPORT-STORAGE · REPORT-PWA ·
      REPORT-BARCODE · REPORT-MEAL-PLANNING · REPORT-3D

### Offene Nacharbeiten (blockieren Phase 1 nicht)
- [ ] Red-Max als Quelle nachziehen (vor Phase 13: Three.js/R3F/Dexie-Muster)
- [ ] Redion als Quelle nachziehen (vor P8-Feinschliff: zweite Backup-/Restore-Referenz)
- [ ] Kalender als Quelle nachziehen (vor P7: Wochenansicht-UX)

---

## PHASE 1 — Fundament ✅
- [x] Vite + React + TS strict + Router + ESLint (Scripts: dev/build/preview/typecheck/lint)
- [x] Design Tokens (Nocturne) + base.css + Safe Areas
- [x] Dexie v1: 14 Stores + Indizes + Migrationsgerüst
- [x] Models + Zod-Schemas · utils (dates/ids/numbers)
- [x] Repositories (storage-Schicht)
- [x] AppShell, BottomNav, ErrorBoundary, Toast/Modal/BottomSheet

## PHASE 2 — Onboarding + Seed ✅
- [x] Seed-Logik (einmalig; Basis-Übungen ≠ Demo-Logs)
- [x] Übungskatalog aus `sources/own/babat-red/gym/uebungen.ts` portieren
- [x] Onboarding (5 Schritte) → UserProfile + NutritionGoal

## PHASE 3 — Training (höchste Priorität) ✅
- [x] Übungsbibliothek (Suche, Filter, Custom, Detail + 3D-Platzhalter)
- [x] Pläne + Vorlagen (PPL, Ganzkörper 3T, OK/UK, Zuhause)
- [x] Workout-Modus: aktiver Log, Stepper, Satz fertig, Timer (restEndsAt), Summary
- [x] Resume-Banner + Autosave + History
- [x] calculations/workout.ts (Volumen, PRs, Streak) + Tests

## PHASE 4 — Ernährung ✅
- [x] Foods CRUD + Suche + Favoriten + zuletzt verwendet
- [x] Meal Logging (Live-Berechnung, Snapshot-Entries, editierbar/löschbar)
- [x] Nutrition-Dashboard (Tagesnavigation, Makro-Bars)
- [x] Wasser · calculations/nutrition.ts + Tests

## PHASE 5 — Today-Dashboard ✅
- [x] Greeting, TodayWorkoutCard, MacroSummary, WaterCard, QuickActions, Streak

## PHASE 6 — Fortschritt ✅
- [x] Körperwerte + SVG-Gewichtschart · Trainingsstatistik · Rekorde · Ø kcal/Protein 7 Tage

## PHASE 7 — Planung ✅
- [x] Essensplan (Woche) · Rezepte (MVP) · Einkaufsliste (manuell + aus Plan, Aggregation)

## PHASE 8 — Backup ✅
- [x] Export JSON · Import (Zod, __proto__-Schutz, Vorschau, Merge) + Tests

## PHASE 9 — PWA + iPhone ✅
- [x] vite-plugin-pwa (Prompt-Update) · Manifest + Icons · iPhone-Metas
- [x] Offline-Test · Install-Anleitung · A11y-Pass · Empty States · Responsive-Checks

## PHASE 10 — Abschluss ✅
- [x] typecheck/lint/build grün · 45-Punkte-Checkliste · README · Abschlussbericht

## SPÄTER (nie blockierend)
- [x] Barcode-Kamera (BarcodeDetector) + Open Food Facts (Lookup mit Vorschau)
- [x] 3D: SVG-Figuren + echter Three.js/R3F-Coach (10 Bewegungsmuster, prozedural)
- [ ] KI (Foto→Nährwerte, Empfehlungen)
- [ ] Goal-Timeline, Meal-Plan-Templates, Rezept-URL-Import, Trainings-Heatmap

## RED Fit 2031 — Phase A (Navigation, Körper, Recovery, Quick Log, Coach) ✅

- [x] Navigation 2031: Heute · Training · Ernährung · **Körper** · Mehr (exakt 5 Einträge)
- [x] Körper-Startseite `/body`: Readiness, Gewichtstrend (30 Tage), Körperstatus, Bereichs-Links
- [x] Alte Routen kompatibel: `/progress` bleibt, `/progress/body` → `/body/measurements`
- [x] Recovery-Check-in (Schlaf/Energie/Stress/Muskelkater 1–5, Schlafstunden) — DB v2, additiv
- [x] Erklärbarer Readiness-Score (Faktoren mit Vorzeichen, keine Blackbox) + Tests
- [x] Globales Quick Log: FAB + kontextpriorisiertes Bottom Sheet (Wasser direkt, Gewicht/Recovery als Sheet)
- [x] Heute-Seite: Readiness-Karte + Coach-Sektion (max. 2 deterministische Insights) + Tests
- [x] Backup: recoveryLogs additiv (v1-Backups bleiben importierbar), Vorschau-Label
- [x] docs/2031/ (Vision, IA, Datenmodell V2, 3D-Pipeline, Coach, Mobile Design, Privacy, Integrationen, Migration)
- [x] CLAUDE.md/ARCHITEKTUR.md an Code angeglichen (Three.js-Widerspruch entfernt, Dependency-Regel, Nav 2031)

## RED Fit 2031 — nächste Phasen

- [ ] Phase B: core/-Plattformschicht, Event-System, zentrale Analytics-Engine
- [ ] Phase C: Datenmodell V2 (goals, mediaAssets, progressPhotos additiv), Backup V2, Food-Provenance
- [ ] Phase D: Coach-Ausbau (Weekly Review, Progression-Engine je Plan-Übung), AI-Gateway + Scopes
- [ ] Phase E: 3D-Pipeline (Asset-Manifest, Viewer-Controls, Muscle-Highlighting, Kamera-Presets)
- [ ] Phase F: iPhone-E2E 428×926, Screenshot-Regression, Speicher & Diagnose

## Design-Runde Tokens — Runde 2: Code-Teil abgeschlossen 2026-12-30, Systemlauf offen

- [x] **Design-Runde 2 (Schritte 3 bis 6) abgeschlossen am 2026-12-30, Code-Teil.** Systemlauf
      (typecheck, lint, build), Screenshots 320/390 px hell/dunkel, Blitz-Test und Nav-Messung sind
      **nicht gelaufen**. Abschlussbericht mit Befehlstabelle, Sollpfaden, Liste der bewusst gelassenen
      festen Werte, RED-UI-Tabelle, Tester-Fällen 35 bis 45 und offenen Punkten für Runde 3:
      `obsidian/08-STATUS-UND-TESTS.md` → «Schritt 6 und Abschluss Design-Runde 2».
      Drin: Ernährungs-Fluss (`870c7abd`), Onboarding/Backup/Body/Coach (`39a2bc7e`), Hellmodus-Blitz
      (`da097e50`), setNotes-Eintrag richtiggestellt (`f9ff6f04`), SettingsPage-Nachzug und Workout-
      Komponenten (`e4eca987`). Bewusst draussen: Charts (SVG), About/Privacy/Diagnostics/3D-Demo,
      Nav-Label, `theme-color`-Meta, Grün/Liquid-Glass-Dock (erst V2).
- [ ] Bottom-Nav-Beschriftung zu klein: `src/styles/mobile.css` `.bottom-nav__item` 10,5 px und
      unter 360 px Breite 10 px — unter der 13-px-Grenze. Grösser machen oder Layout anpassen
      (5 Tasten, ≥ 44 px Touch, Text darf nicht abgeschnitten werden).
- [ ] RED-UI-Bilder neu machen: die Bilder vom 2026-12-30 waren ganz weiss (App nicht geladen).
      Mit laufender App messen, Hell + Dunkel, Bottom Nav normal/kompakt, gewählt, Tastatur-Fokus.
- [ ] typecheck/lint/build für diese Runde wirklich ausführen und Zahlen melden.
      Erst danach ChatGPT «Tokens stehen, Build grün» melden.
      Stand 2026-12-30: nur statisch geprüft, nicht gelaufen (Agent kann keine Befehle ausführen).
      Statisch: alle Farb-Tokens in Seiten-TSX (`--on-accent`, `--media-bg`, `--accent-soft`,
      `--accent-shadow`, `--text-soft`, `--text-muted`) sind in `tokens.css` definiert; Änderungen
      sind reine String-Werte in `style`, also kein Typ-Risiko. Auszuführen:
      `npm run typecheck`, `npm run lint`, `npm run build` — Fehlerzahl, Warnungszahl und
      Bundle-Grösse hier eintragen.
- [x] Rot-Hardcodes in Seiten-TSX auf Tokens: `TrainingPage.tsx:97`, `PlanListPage.tsx:30`,
      `OnboardingPage.tsx:106`/`:296` erledigt. Weiss/Schwarz-Hex auf `--on-accent`/`--media-bg`.
- [x] `WorkoutPage.tsx:80-81` Puls-Keyframe auf `color-mix(… var(--accent) …)` umgestellt.
- [x] Hellmodus `--accent-2: #c2410c` (ca. 5,2:1 für Weiss darauf und als Text auf Weiss;
      `#ea580c` hätte nur ca. 3,6:1). Noch am Bild prüfen: Onboarding, `.btn--primary`, FAB.
- [ ] Dunkelmodus: Weiss auf `#f97316` am Verlaufsende ebenfalls nur ca. 2,8:1
      (`.btn--primary`, FAB, Onboarding). Nicht geändert, weil es das Produkt umfärbt —
      Besitzer entscheiden lassen.
- [x] `TrainingPage.tsx:76` Tageskreis auf `--accent-strong` (#dc2626, ca. 4,8:1 mit Weiss).
- [x] `components.css` Overlay und Toast-Schatten auf `--scrim` / `--shadow-raised`
      (hell jeweils leichter).
- [ ] Später optional `--media-scrim` für Foto-Schleier (`PhotosPage.tsx:76`,
      `ExerciseDetailPage.tsx:356`).
- [ ] Kontrast im Bild bestätigen: `--accent-text`/`--danger-text` (#b91c1c hell, #f87171 dunkel)
      bei Sektions-Aktion, Toast-Aktion, Danger-Button, Feldfehler, Desktop-Nav aktiv.

## Abstands-Raster 4/8/12/16/20/24 (fünf Hauptseiten) — Stand 2026-12-30

Status: **geprüft, nicht gelaufen.** typecheck, lint und build hat der Agent nicht ausgeführt.

### Stehen gelassen (Abweichung > 2 px)
- [ ] `src/features/settings/SettingsPage.tsx:281` `marginTop: 30` über «Alle lokalen Daten löschen».
      Nächster Rasterwert 24 (6 px weg). Absichtlich grösserer Abstand vor der Gefahr-Aktion.
      Besitzer entscheiden: auf `var(--space-6)` (24) setzen oder ein Token `--space-8` (32) anlegen.
      Sonst keine Zahlenwerte für gap/padding/margin mehr in den fünf Seiten
      (`TrainingPage.tsx:69` `margin: "0 auto"` ist kein Rasterwert und bleibt).

### Bottom Nav: statisch geprüft, kein Bild
Rechnung aus `mobile.css` und `components.css` (alle Werte über `--safe-bottom`, das kürzt sich weg):
- Seitenende: `.app-shell__content` unten = Nav-Höhe 76 + 40 = 116 px Platz. Oberkante Nav = 10 + 76 = 86 px.
  Letztes Element endet also 30 px über der Nav. Nicht verdeckt.
- Die Raster-Änderungen (14→16, 10→12, auch `TrainingPage.tsx:368` `marginTop` 16) liegen **über**
  dem letzten Element. Sie machen die Seite nur länger, der Abstand zur Nav bleibt gleich.
- Toast: unten bei 76 + 14 = 90 px, 4 px über der Nav. Nicht verdeckt.
- [x] **Alter Fund, nicht durch das Raster verursacht (Code behoben in Schritt 4, `mobile.css` + 96 px;
      Bild offen, siehe nächstes Kästchen):** FAB (`.fab`, 56 px, unten bei 76 + 24 = 100 px,
      oben bei 156 px) liegt am Seitenende rechts über den unteren 40 px des letzten Elements.
      Betroffen: der volle Knopf «Manuelles Workout starten» (`TrainingPage.tsx:368`) und
      «Alle lokalen Daten löschen» (`SettingsPage.tsx:281`), Höhe 52 px. Ursache: unteres Padding
      von `.app-shell__content` (`mobile.css:14`, +40 px) ist kleiner als die FAB-Oberkante (+80 px).
      Lösung in CSS (in dieser Runde gesperrt): `+ 40px` auf `+ 96px` (56 px FAB + 24 + 16 Luft).
- [ ] Mit Bildern bestätigen: 390×844 und 428×926, jede der fünf Seiten ganz nach unten gerollt,
      Bottom Nav normal und kompakt, mit FAB.

### Bildlauf: warum die ersten Bilder weiss waren
- Ursache: `fahren.mjs` macht das Bild 600 ms nach «load». Bei kaltem Vite-Server ist der Modulbaum
  dann noch nicht ausgewertet. Alle CSS-Dateien hängen an `src/main.tsx`, darum war nicht einmal der
  dunkle Hintergrund da. Der Vergleich «0.0 % anders» war leer gegen leer und zählt nicht.
- Lösung: `scripts/red-ui/hauptseiten.mjs` als `--vorher`. Es wartet auf `.app-shell`, auf einen
  gesetzten Body-Hintergrund und auf das gewählte `data-theme`, sonst bricht es ab (kein leeres Bild).
  Es füllt Demodaten über `seedDemoData()` ein (nur Dev-Server, sonst nur Onboarding fertig) und
  fährt jede Hauptseite dunkel/hell, oben/unten:
  `node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten --vorher scripts/red-ui/hauptseiten.mjs --fenster 390x844@2,428x926@3`
- [ ] Lauf ausführen und alle 40 Bilder ansehen (noch nicht gelaufen).
- Systemlauf 2026-12-30: `.red-loop-anhang/ergebnis-1..3.png` sind wieder ganz weiss. Weiss heisst: nicht
  einmal `base.css` war aktiv (sonst wäre der Body dunkel), also lief `src/main.tsx` beim Bild noch nicht.
  Statisch geprüft: die fünf Seiten haben keinen Syntaxfehler bei den `var(--space-*)`-Werten, und Routen,
  `.app-shell`, `seedDemoData`, `updateMetadata`, `data-theme` und die DB `red-fit`, auf die das Modul
  wartet, gibt es im Code. Die Bilder zählen nicht. RED UI bleibt **nicht OK**, bis der Lauf oben mit
  `--vorher` gelaufen ist und die 40 Bilder angesehen sind.
- Offen: Bottom Nav «kompakt» ist im Modul nicht eingestellt; kompakt fehlt im Lauf noch.

## Schriftgrössen der fünf Hauptseiten auf Tokens — Stand 2026-12-30

Status: **geprüft, nicht gelaufen.** typecheck, lint und build hat der Agent nicht ausgeführt.
Grep: in Today, Training, Nutrition und Progress steht bei `fontSize` in style-Objekten keine Zahl mehr.
MorePage hatte schon vorher keine. Übrig sind nur die SVG-Attribute `ProgressPage.tsx:104/114/137/144`
(`fontSize={12}`, bleiben absichtlich so).

### Bilder: warum sie «RED Fit lädt …» zeigten
- Ursache: Das `--vorher`-Modul `scripts/red-ui/hauptseiten.mjs` hat nur geprüft, ob `#root` ein Kind hat.
  Der Ladetext `<p class="boot-fallback">` aus `index.html` ist selbst so ein Kind. Die Prüfung war also
  schon beim Ladebildschirm erfüllt.
- Behoben: Das Modul wartet jetzt, bis `.boot-fallback` weg ist, `.app-shell` und `nav.bottom-nav` da sind
  und in `.app-shell__content` kein `.skeleton` mehr steht. Sonst bricht es mit einer Meldung ab.
  `/more` ist dazugekommen (vorher fehlte die fünfte Hauptseite).
- `scripts/red-ui-hauptseiten.mjs`: kam in dieser Runde als zweites Wartemodul dazu, ist ein Werkzeug und
  ändert nichts an der Oberfläche. Es ist jetzt nur noch ein Verweis auf `scripts/red-ui/hauptseiten.mjs`,
  damit es nicht zwei Fassungen gibt.
- [ ] Lauf ausführen und Bilder ansehen (noch nicht gelaufen):
  `node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/schrift --vorher scripts/red-ui-hauptseiten.mjs --fenster 320x640@2,390x844@2`

### Änderungen ausserhalb der Tabelle
- `overflowWrap: "anywhere"` an `TodayPage.tsx:473`, `TrainingPage.tsx:198` und `:216`. Grund: Mit der
  grösseren Schrift (14 → 15, 16 → 17) sollen lange Plan- und Workout-Namen umbrechen statt über den
  Kartenrand zu laufen. Behalten.
- `TrainingPage.tsx:62` Wochentag-Kürzel: `--text-xs` (12) → `--text-sm` (13), weil Text unter 13 px
  nicht erlaubt ist. Zwei Buchstaben in sieben Spalten passen auch bei 320 px.

### Offen
- [ ] `TrainingPage.tsx:216` Name des aktiven Plans ist von 19 auf 17 px (`--text-lg`) geschrumpft, die
      einzige Stelle, die kleiner wird. Im Bild bei 390 px neben den 22 px auf Heute ansehen. Wirkt er zu
      schwach, `--text-xl` nehmen.
- [x] `--text-soft` angehoben (Kontrast nachgerechnet, nicht im Bild gemessen): dunkel `#71717a` → `#95959d`
      (≈ 5,1 : 1 auf `--surface`, ≈ 4,6 : 1 auf `--surface-3`; `#8b8b94` hätte auf `--surface-3` nur ≈ 4,1 : 1).
      Hell `#71717a` → `#66666e` (≈ 5,7 : 1 auf Weiss, ≈ 4,6 : 1 auf `--surface-3`; vorher ≈ 3,9 : 1).
      Betrifft u. a. `TrainingPage.tsx:62/77`, `NutritionPage.tsx:522/602`, `ProgressPage.tsx:384`,
      `TodayPage.tsx:313`. Im Bild prüfen: bleibt `--text-soft` sichtbar schwächer als `--text-muted`?
- [x] Eigener Schritt: Unterseiten (u. a. `PlanListPage.tsx:155`, `ScanPage.tsx`, `BackupPage.tsx`) haben
      noch `fontSize: 14`, die Hauptseiten jetzt 15 px. Auf dieselben Tokens umstellen.
      Erledigt 2026-12-30 für Training (Schritt 5), Ernährung, Onboarding, Backup, Body, Coach (Schritt 6);
      Grep `src/features/nutrition/**` und `BackupPage.tsx`: 0 feste Werte. Bewusst offen: About, Privacy,
      Diagnostics, 3D-Demo, Charts (Liste im Abschlussbericht, Runde 3).
- [ ] Runde 3: Nebenpfade About/Privacy/Diagnostics/3D-Demo (31 Werte) und Charts (SVG-Attribute getrennt,
      Heatmap 10 px) auf Tokens; `theme-color`-Meta je Theme (`index.html:9`); Ausnahmen entscheiden
      (`marginTop: 30`, Workout-Titel 24 px, Onboarding `28px 0`); Grün/Liquid-Glass-Dock erst V2.
- [ ] `--text-xs` ist 12 px und liegt damit unter 13 px. Prüfen, ob der Token auf 13 px soll oder entfällt.
- [ ] Systemlauf fehlt: `npm run typecheck && npm run lint && npm run build`, danach
      `fahren.mjs … --vorher scripts/red-ui-hauptseiten.mjs --fenster 320x640@2,390x844@2`, alle 6 Seiten
      hell und dunkel, oben und unten, 320 px mit langem Plannamen. Bis dahin «geprüft, nicht gelaufen».
- [x] Token `--text-2xl` (26px) steht in `tokens.css:75`; `components.css` und `mobile.css` nutzen nur noch
      `var(--text-*)`, ausser 16 px für Eingaben/Grundschrift (`components.css:10/339`) und dem Nav-Label
      (`mobile.css:98/170`, 10.5/10 px, bleibt bis zur Messung mit `tools/nav-pruefung.mjs`).

### Bilder der CSS-Runde: warum sie wieder «RED Fit lädt …» zeigten
- Befund: Drei Bilder (Computer, Tablet, Handy) zeigen nur den Boot-Text aus `index.html:30`.
- Ursache: Der Lauf ging ohne `--vorher` und ohne `--fenster`. Das sind genau die Standardfenster von
  `fahren.mjs` (1280/1440/860/390), und ohne Wartemodul fotografiert es 600 ms nach «load», bevor React
  den Boot-Text ersetzt hat. Kein Startfehler der App: `src/main.tsx` lädt die CSS-Dateien unverändert,
  und reine CSS-Änderungen können das Rendern nicht stoppen. Das Wartemodul war schon richtig
  (`scripts/red-ui/hauptseiten.mjs` wartet, bis `.boot-fallback` weg und `nav.bottom-nav` da ist).
- Zwischenstand: Ein Script `red-ui:bilder` in `package.json` war die erste Antwort darauf. Wieder
  entfernt (2026-12-30), weil es auf `.red-loop-anhang/` zeigte, das nicht im Repo liegt: nach dem
  Commit wäre `npm run red-ui:bilder` in jedem anderen Checkout ins Leere gelaufen. Ausserdem lag die
  Änderung ausserhalb des Auftrags (nur tokens/components/mobile.css). Der vollständige Befehl steht
  im Kopf von `scripts/red-ui/hauptseiten.mjs` und hier:
  `node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/schrift --projekt . --vorher scripts/red-ui-hauptseiten.mjs --fenster 320x640@2,390x844@2`
- Zweiter Systemlauf 2026-12-30: `ergebnis-1..3.png` zeigen wieder nur «RED Fit lädt …» (Bild 3 geöffnet
  und bestätigt). Gleiche Ursache: der Lauf ging erneut ohne `--vorher`. Die App kann das nicht
  verhindern, ein kalter Vite-Server braucht länger als 600 ms. Der Lauf mit Wartemodul ist Pflicht.
- [ ] Befehl oben ausführen und alle Bilder ansehen (noch nicht gelaufen). Bleibt der Boot-Text, bricht
      das Modul ab; dann Konsole lesen und den Startfehler zuerst beheben.
- [x] `mobile.css` Quick-Action-Label 12 → 13 px (`--text-sm`), weil der Token-Kommentar in `tokens.css`
      `--text-xs` für Knöpfe ausschliesst und das Label auf einem Button steht. Damit «Mahlzeit» bei
      320 px nicht umbricht: Gap 10 → 8 px und Padding `14px 4px` → `14px 2px`, dazu `min-width: 0`.
      Rechnung: 276 px Inhalt − 3 × 8 px = 252 / 4 = 63 px je Kachel, − 4 px Padding − 2 px Rand =
      57 px für Text. «Mahlzeit» (M a h l z e i t) bei 13 px semibold Inter ≈ 51 px (die frühere
      Schätzung 58 px zählte jeden Buchstaben als breit). Ernährung hat 3 Spalten: 86 px je Kachel,
      «Lebensmittel» ≈ 78 px. Nicht im Bild bestätigt; bei 320 px dunkel und hell prüfen, ob eine
      Beschriftung zweizeilig wird.
