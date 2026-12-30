---
tags: [red-fit, status, verification]
updated: 2026-12-30
---
# Gesicherter Projektstand / Testprotokoll

## 2026-11-10 — Agents 01–05: gemeinsame Integrations-PR (Quelle, kein Release)

- Integrationsbranch `integration/red-fit-opengym-iphone-20261110` sammelt PRs #11, #12, #13, #14 und #15 in einem einzigen Draft gegen `main`. Original-openGym ist die Produktbasis. Bei Integration wurden native TabBar/React-Bridge, RED-Morph-Home und Ernährungskarte bewusst kombiniert.
- Separate Evidenz: der letzte Agent-04-iOS-XCUITest `42733050029` scheiterte am Onboarding/Home-Übergang. Kein integrierter iPhone-Gerätetest oder signiertes IPA nachgewiesen. GitHub-Sichtbarkeit zur Prüfung `public`.
- Gesamt-CI, Sicherheits-/Datenmigration, Apple-Signing und tatsächliche Installation sind nach Integration offen; siehe `docs/agent-runs/00-consolidated-integration.md`.


## 2026-11-09 — Agent 03: volle original-openGym-Tests bestanden

- GitHub Actions `42711524409` **completed/success**: `npm test` im vollständigen originalen openGym-Frontend `vendor/opengym-upstream/frontend/` ergibt **657/657 Testdateien mit 7'893/7'893 bestandenen Tests**. Zusätzlich isolierte Ernährungs-Vitest-Suite **61/61**, mobiler Vite-Build und Bundle-Flavour-Kontrolle **success**. Alle Angaben gegen den tatsächlichen Runner-Log und Job-Steps überprüft.
- Neue getrennte CI-Nachprüfung auf dem Agent-03-Branch: alter Kompatibilitätstester `scripts/check-bundle-syntax.mjs` für Safari 15.5, `npx cap copy ios` (nur Webdateien in das bestehende iOS-Capacitor-Verzeichnis auf dem CI-Runner kopieren, **kein iOS-Build**) und `scripts/check-mobile-bundle.mjs` plus Prüfung des kopierten Nutrition-JS. Neue Schritte bei Dokumentation **noch in progress**, nicht als erfolgreich markieren.
- **Offen:** echte iPhone-IPA/Xcode-Signierung, Betrieb auf iPhone, WKWebView-IndexedDB-v1→v2-Migration und Datenbackup-Roundtrip, zusammengeführtes Workout-/Nutrition-Backup sowie separater alter Root-App-Lintfehler. Kein Merge in `main`.
- Detailprotokoll: `docs/agent-runs/03-opengym-nutrition.md`. PR #15.

## 2026-11-09 — Agent 03: original-openGym Ernährung auf echter CI geprüft (nur PR #15)

- **Neu eingerichtete Original-Frontend-CI**: `.github/workflows/opengym-nutrition.yml` führt ausschliesslich unter `vendor/opengym-upstream/frontend` `npm ci`, `npx vitest run src/nutrition` und `VITE_MOBILE=1 npm run build` aus; eigene Prüfung des mobilen `dist/index.html`.
- **Tatsächlich erfolgreicher GitHub-Actions-Run `42710935902`**: Vitest **61/61 Tests (6 Dateien) bestanden**, Vite v8.3.5 **475 Module**, mobile Browser-/WebView-Bundle erfolgreich erzeugt und Mobile-Flavour bestätigt. Logs und einzelne Steps eingesehen. Keine erfolgreiche iOS-IPA-/Xcode-/Capacitor-Sync-/Geräte-QA behauptet.
- Nutrition enthält Lebensmittel, Rezepte mit gekochtem Gesamtgewicht, Ernährungstagebuch, v2-IDB-Mahlzeitenplanung, daraus abgeleitete 7-Tage-Einkaufsliste, native Dokumentensicherungen und additive v1/v2-JSON-Wiederherstellung. Details und verbleibende Risiken: `docs/agent-runs/03-opengym-nutrition.md`.
- **Weiter offen:** Root-`.github/workflows/ci.yml` blockiert durch vorhandenes Lint-`no-control-regex` in `src/services/workout/setNotes.ts` (auf main und Agent-03-Branch identisch); getrennte originale openGym-Gesamttests, nativer iPhone-/Dateisystem-/IndexedDB-Roundtrip und gemeinsames Workout-/Nutrition-Backup.
- PR #15 gegen `main` bleibt **offen**. Kein eigener Merge/kein direkter Push auf `main`.

## Bereits im vorhandenen RED-Fit-Code dokumentiert
- React/TypeScript-PWA mit Navigation, Training, Ernährung, Körper, Plänen, Backup und Einstellungen.
- openGym-beeinflusste Warm-ups und Supersets, persistentes Workout und Revisionsschutz.
- Dietry-inspirierte Energiebedarfsschätzung, Mahlzeitenschätzungen und optionale Gekocht-/Roh-Umrechnung.
- wger: 789 zugeschriebene Offline-Katalogübungen und Import mit Vorschau.
- Windows-Tauri-Projektgerüst sowie iOS-Capacitor-Konfiguration; native Hash-Navigation.
- `docs/INTEGRATION-ROADMAP.md` nennt 21 lokal ausgeführte Node-Selftest-Suiten mit 166 Tests und dokumentiert noch offene CI-/native Builds. Das ist ein **dokumentierter früherer Nachweis**, kein frisch hier durchgeführter App-Build.

## Aktuelle Verifikation bei Erstellung dieses Vaults
- Repository `Redurbabat/Red-Fit` per GitHub-Zugriff geöffnet; `main` und bestehender Integrationsbranch wurden gesichtet.
- `Redurbabat/RED-Morph` Skill/Designsystem/Touch Kit und `Redurbabat/BBT-Bit` Einstieg/Designsystem gelesen.
- Drei ZIPs lokal nach SHA-256 geprüft: Details [[02-QUELLEN-UND-ARCHIVE]]. `openGym-main/NOTICE.md` gelesen und gesondert lizenzierte Medien erkannt.
- Elf bereitgestellte BBT-/SwiftUI-Markdown-Skills als **Referenz** gelesen.
- Nicht durchgeführt: `npm ci`, echter React-Build, iOS-/Android-/Windows-App-Build, Realgerät-/Simulatorprüfung oder vollständige neue Datenmigration.

## 2026-11-08 — Direktänderung auf main: Android Native Bootstrap
- Gepinntes `@capacitor/android@8.6.0` in `tools/nativeDependencies.mjs` ergänzt; iOS/Core/CLI behalten dieselbe Version.
- `tools/native-deps.selftest.mjs` prüft nun auch Android-Version, Lockfile und richtige Dependency-Gruppe.
- `tools/native-shell.selftest.mjs` prüft Android-Capacitor-Detektion samt Hash-Routing und deaktiviertem PWA-Service-Worker.
- Android-Hinweise in `docs/PLATFORM-BUILDS.md`, `docs/NATIVE-DEPENDENCY-BOOTSTRAP.md` und README ergänzt.
- Status: **Code direkt auf main committed; Tests und npm-Registry-/Android-Studio-Build nicht in dieser Sitzung ausgeführt.** `package.json`/`package-lock.json` enthalten noch keine gebootstrappten nativen Pakete; diese müssen gemeinsam erzeugt und committed werden.


## Jede Folgesitzung ergänzt hier
```text
Datum:
Branch/Commit:
Ziel:
Dateien:
Tatsächlich ausgeführte Befehle und Ergebnisse:
Offene Tests/Blocker:
Nächster konkreter Schritt:
```

**Evidenzprinzip:** „Code committed“ ist nicht „Build grün“, „Konfiguration angelegt“ ist nicht „App installierbar“.

## 2026-11-08 — Cloudflare-Workers-Build `dist` fehlt
- Vom Nutzer gelieferter Cloudflare-Log (13:39 UTC): `npm clean-install` erfolgreich, 512 Pakete, dann `npx wrangler deploy` ohne vorherigen Build. Fehler: `assets.directory` zeigt auf nicht vorhandenes `/opt/buildhome/repo/dist`.
- `package.json` auf `main` um **`deploy:workers`** (`npm run build && npx wrangler deploy --config wrangler.jsonc`) und **`deploy:pages`** ergänzt; keine Änderung am Dependency-Lockfile nötig, da nur Scripts hinzugefügt.
- `docs/CLOUDFLARE-DEPLOY.md` dokumentiert nun die Cloudflare-Dashboard-Einstellungen: Workers **Build command `npm run build`**, **Deploy command `npx wrangler deploy`**, Root `/`; alternativ Deploy command `npm run deploy:workers` ohne separaten Build command.
- **WICHTIG:** Cloudflare Workers Builds ignoriert aktuell benutzerdefinierte `build.command`-Einstellungen in Wrangler-Konfigurationsdateien. GitHub kann die bereits gespeicherten Cloudflare-Dashboard-Build-Einstellungen nicht automatisch korrigieren.
- Status: **Code/Dokumentation direkt auf main aktualisiert**. Weder neuer Cloudflare-Build noch Live-Bereitstellung wurde im Chat verifiziert. Die `glob`-Warnung im Nutzerprotokoll war nicht fatal.
- **Nächster Schritt:** Im Cloudflare-Worker-Projekt `Settings → Build` setzen, neuen Deploy starten, `dist`-Build und Produktions-URL prüfen; danach Deep Links, Workout-Datenerhalt, Offline-PWA und Update testen.


## 2026-11-08 — Cloudflare-Deployment: zusätzliche Absicherung
- Der ursprüngliche Cloudflare-Log zeigte einen erfolgreich durchgelaufenen Dependency-Install, aber **kein** `npm run build` vor `npx wrangler deploy`; dadurch fehlte `dist/`.
- Als direkter `main`-Fix existiert nun zusätzlich `npm run deploy:cloudflare` = `npm run build && npx wrangler deploy`. Vorhandenes `deploy:workers` baut ebenfalls zuerst.
- `tools/cloudflare-deploy.selftest.mjs` hinzugefügt und an die tatsächlich vorhandenen Worker-Deploy-Skripte und `docs/CLOUDFLARE-DEPLOY.md` angepasst.
- Der aktuelle GitHub-`main`-Inhalt von `package.json`, `wrangler.jsonc`, Cloudflare-Dokumentation und Test wurde direkt geprüft: **11/11 deklarative Konfigurations-/Dokumentationsabgleiche erfüllt**. Dies ist **kein** ausgeführter Node-Selftest, kein Vite-Build und kein bestätigter Remote-Deploy.
- Cloudflare-Dashboard muss weiterhin `Build command = npm run build`, `Deploy command = npx wrangler deploy` verwenden; alternativ bei leerem Build-Feld `Deploy command = npm run deploy:workers`. Ein GitHub-Push ändert diese Remote-Einstellung nicht.
- Bei unverifiziertem Cloudflare-Zugang ist das erneute Auslösen und die Validierung einer Live-URL **ausstehend**. Website-Deployment ist zudem nicht automatisch privat, obwohl GitHub privat ist.


## 2026-11-08 — Workers Build erreicht TypeScript, Backup-Test TS2352
- Cloudflare Workers Build vom 2026-11-08, **13:59–14:00 UTC** (vom Nutzer bereitgestellter Build-Log): `npm clean-install` installierte 512 Pakete; **`npm run build` wurde korrekt gestartet**, danach scheiterte TypeScript an `src/services/backup/backupSnapshot.test.ts(48,21)`, Fehler **TS2352** (Typ `string | Table<...>` zu `unknown[]`).
- Änderung direkt auf `main`: `src/services/backup/backupSnapshot.test.ts` prüft den von `vi.spyOn(db, "transaction")` erfassten Scope jetzt zur Laufzeit mit `Array.isArray`, statt ihn blind als Array umzudeuten. Die Backuplogik selbst, Datenbankmigrationen und Nutzerdaten blieben unverändert.
- Commit: `991c4c1def6960020a9c96276daa3187f50b92d4`.
- Prüfung: Die GitHub-Datei und ihr tatsächlicher Backup-Transaktionsaufruf (`collectBackupData` über ein Tabellen-Array) wurden abgeglichen. **Kein vollständiger TypeScript-/Vite-Build und kein neuer Cloudflare-Deploy in dieser Sitzung verifiziert.**
- Nächster Schritt: Cloudflare Worker erneut von `main` bauen; `tsc && vite build`, Asset-Upload und Deployergebnis prüfen. Bei weiteren TS-Fehlern genaue Logs prüfen und gezielt beheben. Eine Worker-URL ist ohne erfolgreiche Deployment-Antwort nicht verifiziert.


## 2026-11-08 — RED Morph / BBT-Bit inspiriertes Bottom Dock
- Neues React-Dock im Branch `feat/red-morph-bottom-dock-20261108`: weiterhin fünf echte Bereiche; nach abwärtsgerichtetem Scrollen minimiert das Dock (Icons bleiben ≥44px erreichbar), beim Aufwärtsscrollen wird es wieder ausgeklappt.
- Ein-Produkt-Regel beachtet: kein BBT-Bit-Musikplayer und kein SwiftUI-Code. Desktop-Sidebar und Workout-Fullscreen bleiben unverändert.
- Geänderte Dateien: `src/components/layout/BottomNav.tsx`, `dockBehavior.ts`, `src/app/AppShell.tsx`, `src/styles/mobile.css`, `tokens.css`, `components.css`; Tests `tools/dock-behavior.selftest.mjs` und `BottomNav.test.tsx`; Detaildoku `docs/RED-MORPH-BOTTOM-DOCK.md` und [[10-DOCK-RED-MORPH]].
- Tatsächlich ausgeführt: `node --experimental-strip-types --test tools/dock-behavior.selftest.mjs` auf Node 22.16.0 in isoliertem lokalem Quelltest (**7/7 erfolgreich**); TypeScript-`transpileModule`-Syntaxanalyse für drei TS/TSX-Dateien erfolgreich.
- **Nicht verifiziert:** `npm ci`, vollständiger Typecheck, ESLint, Vitest-UI-Test, Vite-Build, Cloudflare-Deployment und echte iOS-/Android-/Windows-UI. Keine native SwiftUI-Parität behaupten.
- Next: PR nach `main`, danach Cloudflare-Build prüfen und auf iPhone/Android Accessibility, Safe Areas, Scrollrichtung und Quick-Log-Überlagerung abnehmen.

- **Nachtrag:** UI-Änderung wurde über [PR #8](https://github.com/Redurbabat/Red-Fit/pull/8) per Squash nach `main` gemergt (Merge-Commit `42a70bd8e6ee528b42a3e539f06e5cc4eec5c5a8`). GitHub-Dateien auf `main` nach Merge erneut geprüft: Dock, routenbasierter Reset und [[10-DOCK-RED-MORPH]] vorhanden. Tests/Native-Builds bleiben wie oben beschrieben offen.


## 2026-11-08 — Cloudflare-Offline-Regressionsprüfung an Dokumentation angepasst
- **Ist-Stand vorher:** `main` enthielt den bereits gemergten RED-Morph-Dock (PR #8) und den Cloudflare-Fix; `tools/cloudflare-deploy.selftest.mjs` verlangte aber zwei inzwischen veraltete Textpassagen in der Cloudflare-Anleitung. Bei Ausführung wäre der Dokumentations-Assertion-Teil deshalb fehlgeschlagen.
- **Fix auf `main`:** `tools/cloudflare-deploy.selftest.mjs` erwartet nun den tatsächlich dokumentierten `npm run deploy:workers`-Befehl und prüft die Warnung zu von Workers Builds ignorierten `build.command`-Einstellungen. Keine Änderung an Cloudflare-Produktivkonfiguration, Fachlogik, Dependencies, Schema oder Nutzerdaten.
- **Code-Commit:** `286e7a4aa2b7f459d53019dde3455665d0de86ad`.
- **Tatsächlicher Nachweis:** Die Inhalte von `main` (`package.json`, `wrangler.jsonc`, `docs/CLOUDFLARE-DEPLOY.md`, `tools/cloudflare-deploy.selftest.mjs`) über GitHub abgerufen und **12/12 direkte Konfigurations-/Textchecks** gegen genau diese Inhalte erfolgreich ausgeführt. Kein npm-/Node-Testlauf, kein vollständiger Vite- oder Cloudflare-Build in dieser Sitzung; ein erfolgreicher Deployment-Status ist weiter unbelegt.
- **Weiter:** `npm run test:offline`, `npm run typecheck && npm run lint && npm run test && npm run build` auf einem Checkout mit Abhängigkeiten ausführen; Cloudflare Workers von neuestem `main` deployen und echte URL/Offline-Verhalten testen. Den Browser-/Cloudflare-Erfolg erst nach Lognachweis abhaken.


## 2026-11-08 — Cloudflare-Konfigurationstest real ausgeführt (3/3)

- **Aufgabe:** Den zuvor reparierten Deployment-Test erstmals tatsächlich ausführen, ohne einen erfolgreichen Cloudflare-Deploy vorzutäuschen.
- **Reproduktionsumgebung:** Node.js `v22.16.0`; Projektdateien in einem isolierten lokalen Testverzeichnis aus dem aktuellen GitHub-`main` nachgebildet; GitHub-Checkout über Netzwerk nicht möglich (DNS für github.com nicht erreichbar).
- **Bytegenauer Nachweis gegen `main` via `git hash-object`:**
  - `package.json` → `7155d1d203c8c04552f4ec1887099531f92dd293`
  - `wrangler.jsonc` → `cdf6a411cdf16a633dfcb6f3f10d4973283e4832`
  - `docs/CLOUDFLARE-DEPLOY.md` → `7c51f0937f31b84d8310ec9807e27568ecf33d50`
  - `tools/cloudflare-deploy.selftest.mjs` → `5166826ea41c1d9cf649329358471c384b2198cc`
- **Tatsächlich ausgeführt:** `node --test tools/cloudflare-deploy.selftest.mjs` im Testverzeichnis.
- **Ergebnis:** `tests 3, pass 3, fail 0` (Node TAP); geprüft wurden Build-vor-Wrangler-Skript, statische Asset-/SPA-Konfiguration und Abgleich der dokumentierten Cloudflare-Einstellungen.
- **Keine neuen Produktdateien geändert:** Das ist ein Nachweis der vorher committeten Korrektur. **Nicht getestet:** andere `tools/*.selftest.mjs`-Suiten, `npm ci`, TypeScript, ESLint, vollständige Vitest-Suite, Vite-Bundle, echte Cloudflare-Live-URL.
- **Nächster Schritt:** aktuellen Cloudflare-Build nach neuestem `main` anhand der Remote-Logs prüfen; nur nach tatsächlichem `vite build`-Erfolg die Worker-Asset-Auslieferung und Datenintegrität auf echter URL testen.


## 2026-11-08 — Android/iOS/Windows Native-Bootstrap wirklich getestet (16/16)

- **Neuer verifizierter Schritt:** Die drei Produktions-/Testmodule von GitHub-`main` wurden in ein isoliertes lokales Testverzeichnis übertragen und per `git hash-object` bytegenau mit GitHub abgeglichen:
  - `tools/nativeDependencies.mjs`: `63cc7d8f2d1425bda14d5606445f0f45362672a0`
  - `tools/bootstrap-native.mjs`: `03bd277316f5e29675340d042ac88ea32fbe7071`
  - `tools/native-deps.selftest.mjs`: `7e1d73fb4aae348eb1b42a84d49c62cfa650c3b4`
- **Tatsächlich ausgeführt:** `node --test tools/native-deps.selftest.mjs` unter Node `v22.16.0` im isolierten lokalen Dateibaum. **TAP: 16/16 bestanden, 0 Fehler.** Test umfasst Android-iOS-Core-CLI-Versionen, `@tauri-apps/cli`, Lockfile-V3-Validierung, Fehlkonfigurationen, `--plan`, `--check`, CLI-Fehlercodes sowie einen simulierten fehlgeschlagenen npm-Installationsvorgang mit Rollback beider Manifeste. Testlog liegt lokal in `redfit-native-verify/TEST-RESULTS.log`; kein nativer Paketdownload.
- **Aktuelle reale Lockfile-Lage direkt auf GitHub-`main` geprüft:** `package.json` Blob `7155d1d203c8c04552f4ec1887099531f92dd293`, `package-lock.json` Blob `4307551d9b3c6654fad472d2c72fe92c57fa56c1`. Alle fünf nativen Pakete fehlen aktuell sowohl als direkte Deklaration als auch als aufgelöste Lockfile-Einträge.
- **CI-Runner-Nachweis neu geprüft:** PR #8 (Actions Run `42488857176`) und PR #9 (Run `42489024356`) enthalten jeweils zwei fehlgeschlagene Jobs ohne einzige ausgeführte Step-Zeile; Job-Logs per GitHub-Actions-API mit `BlobNotFound` nicht verfügbar. Das spricht für einen vorgelagerten CI-Blocker, dessen genaue Ursache aus den verfügbaren Daten nicht bestimmbar ist.
- **Repository-Dokumentation aktualisiert:** `docs/NATIVE-DEPENDENCY-BOOTSTRAP.md` und `obsidian/07-BACKLOG.md` geben nun 16/16, den aktuellen `main`-Kontext und die offenen native-Paket-/Lockfile-Schritte an.
- **Nicht ausgeführt / nicht behauptet:** echtes `native:bootstrap` mit npm-Registry, `npm ci` mit den nativen Paketen, vollständiger Web-Build, Cloudflare-Deployment, Xcode-/Android-Studio-/Windows-Installer-Build.
- **Nächster konkreter Schritt:** Auf einem Checkout mit npm-Registry-Zugriff `npm run native:bootstrap && npm run native:check && npm ci` ausführen, `package.json` **und** `package-lock.json` zusammen auf `main` committen, dann `typecheck`, `lint`, `test`, `build` und reale native Builds prüfen. Vorher GitHub-Actions-Konto-/Runner-Berechtigung über die GitHub-Oberfläche klären.


## 2026-11-08 — Persönliche Trainingsrekorde korrigiert (Gewicht, Wiederholungen, Eigengewicht)

- **Ausgangspunkt:** Die native npm-Bootstrap-Aufgabe bleibt blockiert, weil `registry.npmjs.org` im lokalen Runner nicht erreichbar ist (`npm view @capacitor/core@8.6.0 version` → `EAI_AGAIN`). `package.json`/`package-lock.json` wurden deshalb bewusst nicht halbseitig aktualisiert.
- **Konkreter Funktionsfehler:** `findNewRecords` erkannte bisher nur ein höheres Höchstgewicht, nicht mehr Wiederholungen bei gleichem Gewicht. Außerdem konnten Null-Wiederholungs-Sätze und verworfene Trainings als neue Rekorde erscheinen. Die Zusammenfassungsseite stellte bodyweight-Rekorde als `0 kg` dar.
- **Produktionsfix direkt auf `main`:** `src/services/calculations/workout.ts` erkennt jetzt ein höheres Höchstgewicht **oder** mehr Wiederholungen beim bisherigen Höchstgewicht (einschließlich `weightKg=0`); filtert abgeschlossene 0-Wiederholungs-Sätze für die PR-Berechnung; beendet die PR-Auswertung früh für andere Status als `completed`.
- **UI auf `main`:** `src/features/training/workout/WorkoutSummaryPage.tsx` zeigt Eigengewicht als Wiederholungsbestwert statt `0 kg` an, Gewichts-/Wiederholungsrekorde bei geladenen Übungen klar bezeichnet.
- **Regressionen:** `src/services/calculations/workout.test.ts` aktualisiert (bestehende `80 kg × 10` gegen `80 kg × 8`-Annahme berichtigt) und erweitert: höhere Reps bei gleichem Gewicht, unveränderte Bestleistung, Eigengewicht und Nicht-Rekorde bei 0 Wdh., aktiv/abgebrochen. Neue `tools/workout-records.selftest.mjs` lädt ohne npm den tatsächlichen `workout.ts` über die eingebaute Node-TypeScript-Typentfernung; für nicht zu testende Datumsfunktionen werden explizit Stubs verwendet.
- **Tatsächlich ausgeführt:** 9/9 fokussierte Auswertungsprüfungen wurden auf aus dem aktuellen GitHub-Produktionsquelltext extrahierten **unverändert übernommenen Funktionskörpern** im JavaScript-Isolat ausgeführt: höhere Last, mehr Reps, Gleichstand, Eigengewicht, 0-Reps, unvollständige Sätze, Abbruch, aktiv und neue Übung. Alle bestanden. Diese Prüfung ersetzt **nicht** den vollständigen Node-Selftest, Vitest, Typecheck oder Build.
- **Commits:** `9ada120` PR-Reps, `4627a25` Vitest, `08638ed` Eigengewichts-UI, `380da87` Abbruchschutz, `59b0b2e` Status-Vitest, `aca2d88` source-backed Node-Selftest.
- **Offen:** `node --test tools/workout-records.selftest.mjs` im vollständigen Checkout, vollständiger `npm ci && npm run typecheck && npm run lint && npm run test && npm run build`, Cloudflare und native Zielgeräte. Diesen Schritt erst nach realen Erfolgslogs abhaken.
- **Nächster Schritt:** Den source-backed Selbsttest mit echtem Checkout und Node 22.16+ ausführen; danach den aktuellen Cloudflare Worker-Build kontrollieren. Für native Binary-Builds fehlt weiter ein atomar aktualisiertes `package.json` + `package-lock.json`.


## 2026-11-08 — Trainingsrekord-Quellselbsttest real ausgeführt (7/7)

- **Ziel:** Die bisher nur als Quellfunktionsprüfung verifizierte neue Datei `tools/workout-records.selftest.mjs` erstmals tatsächlich mit Node als vollständige Suite ausführen.
- **GitHub-`main` am Testbeginn:** `80a2ba7a721fc0cdd3a73584a55c3a5b66e8bf5f`. Originaldateien aus dem privaten GitHub-Repository in eine isolierte lokale Teststruktur übertragen; GitHub-Blob-SHAs mit `git hash-object` bestätigt:
  - `tools/workout-records.selftest.mjs` → `8dc398b822f1530696ba932697584cad4f53d531`;
  - `src/services/calculations/workout.ts` → `a505f693771d767ce72fd0ed978c7203150e6d1d`.
- **Tatsächlich ausgeführt:** `node --test tools/workout-records.selftest.mjs` unter **Node.js 22.16.0**, TAP-Ergebnis **7 Tests, 7 bestanden, 0 fehlgeschlagen**, Laufzeit 112,8 ms. Gesonderter Testlog im ausführenden Arbeitsverzeichnis `/mnt/data/redfit-pr-verification/TEST-RESULTS.log`.
- **Inhalt:** höheres Gewicht; mehr Wiederholungen bei identischem Spitzengewicht; keine Scheinrekorde bei Gleichstand; Eigengewichts-PR; Null-Wiederholungs-/nicht abgeschlossene Sätze; abgebrochene, aktive und geplante Trainings; mehrere Blöcke derselben Übung.
- **Testgrenze:** Voller neuer npm-freier **Node-Selbsttest** erfolgreich, aber im isolierten Nachbau mit den zwei exakt hash-geprüften `main`-Dateien und gestubbten fremden Datumsfunktionen, **nicht** als `npm ci`, Vitest-Gesamtlauf, Typecheck, Vite-Build oder Cloudflare-/nativer Deploy.
- **Weiterer Dokumentschritt:** `docs/CI-RECOVERY.md` auf bereits zusammengeführte PRs/`main` aktualisiert und veraltete Freigabeformulierung zum unmerged Draft-PR korrigiert; `obsidian/07-BACKLOG.md` markiert den neuen Ausführungsnachweis. Produktionscode unverändert.
- **Nächste offene Aufgabe:** `npm ci && npm run typecheck && npm run lint && npm run test && npm run build` auf einem Checkout mit erreichbarer npm-Registry ausführen; den neuesten Cloudflare-Build und die Live-URL erst nach Logs/HTTP-Prüfung bestätigen. Native npm-Abhängigkeiten fehlen weiterhin im Lockfile.


## 2026-11-08 — Historische Trainingsrekorde zeitlich korrekt (9/9 Node)

- **Befund / echte Reproduktion:** Beim Öffnen älterer Trainings konnte `findNewRecords` den damals aufgestellten Rekord verlieren, weil `WorkoutSummaryPage` `listCompleted()` einschließlich späterer Sitzungen übergibt. Der vorherige Selbsttest wurde mit zwei hinzugefügten Historienfällen **vor der Korrektur** ausgeführt: **7 bestanden, 2 fehlgeschlagen** (`/mnt/data/redfit-pr-chronology/before.log`).
- **Änderung direkt auf `main`:** `src/services/calculations/workout.ts` filtert beim Berechnen historischer persönlicher Rekorde nun auf Datensätze mit `w.date < workout.date` oder bei demselben Kalendertag `w.startedAt < workout.startedAt` (und schließt die eigene ID aus). Keine Schema-/Backup-Migration; bestehende Trainingsdaten bleiben unverändert.
- **Regressionen:** `tools/workout-records.selftest.mjs` besitzt nun echte Datums-/Startzeit-Fix­turen und zusätzliche Fälle für spätere Trainings (anderer Tag und gleicher Tag). Ergänzende Vitest-Fälle sind in `src/services/calculations/workout.test.ts` versioniert.
- **Tatsächlich ausgeführt:** `node --test tools/workout-records.selftest.mjs`, **Node.js 22.16.0**, isoliertes lokales Dateiverzeichnis: **9 Tests bestanden, 0 Fehler** (`/mnt/data/redfit-pr-chronology/after.log`, 108 ms). Die beiden getesteten Dateien sind **bytegleich mit GitHub `main`** (`git hash-object`):
  - `src/services/calculations/workout.ts`: `e0e8703f058993504e9a71075d80614c97b52b9d`
  - `tools/workout-records.selftest.mjs`: `edd530e220e83a2c2201dc3a893c3fca804d8340`
- **Quellfreigabe:** Der Nutzer hat ausdrücklich die Weiterverwendung seines eigenen Repository-Codes für RED Fit erlaubt; in `obsidian/06-LIZENZEN-UND-RECHTE.md` dokumentiert. Daraus folgt keine pauschale Lizenz an fremden Upstream-Inhalten oder gesonderten Gym-visual-Medien.
- **Commits:** `d5e62fb` Produktionsfehler, `bd15eef` Node-Test, `da5c722` Vitest, `68830e9` dokumentierte Freigabe. Full `npm ci`, `vitest`, kompletter TypeScript- und Vite-Build, GitHub-Actions-Runner, Live-Cloudflare und native iPhone/Android/Windows-Builds **nicht** getestet. Dies ist ein fokussierter Regressionserfolg, keine Release-Freigabe.
- **Nächster sinnvoller Schritt:** Vollständige Offline-Regressions-Suite und regulären Build auf tatsächlichem Checkout nachweisen; dann bestehende openGym-/wger-/Dietry-Funktionslücken vergleichen und codebasiert integrieren, ohne Duplikate oder Drittanbieter-Medien.


## 2026-11-08 — Eigentümer bestätigt openGym als direkte Quellcodebasis
- **Nutzerauftrag:** „Kopiere die opengym 1:1 im red fit und aberite ab dort weiter“; danach „Nein es ist meine repo du darfs das nehmen“. Der Originalcode darf daher als Ausgangsbasis übernommen werden; vorheriger reiner Ideen-Transfer nicht mehr die Vorgabe.
- **Identität geprüft:** `DuarteSantos8/openGym`, Commit `8fb98b16861a2728652302a7e6e30c50548493a0` (04.11.2026). Ursprungs-ZIP SHA-256 `7e05a9d05b7401f5b3f1b5a08d1ca63d6f0d55870eccdc2ae3a4c4c79c94ab09`.
- **Tatsächlich bereitgestellt:** Lokales Medien-bereinigtes ZIP aus dem Original mit 8.869 Quelldateien (77.652.954 unkomprimierte Bytes); jede enthaltene Datei wurde gegen ein SHA-256-Prüfmanifest geprüft, **0 Abweichungen**. Container-Archiv SHA-256: `cfa2b63be793ff304b52a3697ce5af13d2beb1d99490ac0430db52310b4d940b`. Nicht im GitHub-Repo abgelegt.
- **Auf GitHub-`main` bereits bytegleich kopiert:** Erster Quellblock inklusive `LICENSE`, `NOTICE.md`, `README.md`, `CHANGELOG.md`, `ROADMAP.md`, `frontend/src/App.jsx`, `frontend/src/main.jsx`, `frontend/index.html`, `frontend/package.json`, `api/server.js`, `api/package.json`; zweiter Block neun React-/CSS-Dateien. Vier Blob-SHAs direkt mit dem Original verglichen und identisch. Ordner `vendor/opengym-upstream/`.
- **Importer:** `tools/import-opengym.py` auf `main` prüft ZIP-SHA, Pfade, Symlinks, kopiert Originalbytes, überspringt identische Bestandsdateien und verhindert Änderungen an abweichenden Bestandsdateien. Keinerlei aktive Produktionsrouting-Umschaltung.
- **Grenze:** 13.108 `catalogue/media/`-Dateien wegen separater Gym-visual-Rechte ausgeschlossen; Lizenz/NOTICE bleiben erhalten. Eigentum am openGym-Code ist nicht automatisch eine Medienlizenz. Auch openGym-API, Auth, Build und Migration sind noch nicht erfolgreich ausgeführt.
- **Arbeitsstand:** Ein PR-/Codeimport in Teilen ist erfolgt, **kein** vollständiger 8.869-Dateien-GitHub-Commit und keine bestätigte openGym-basierte laufende RED-Fit-App. Näheres: `docs/OPENGYM-BASELINE.md`.
- **Nächster Schritt:** Medien-bereinigten Originalquellbaum vervollständigen, dann Frontend/API mit ihren ursprünglichen Abhängigkeiten bauen, Datenmigration gestalten, erst nach Tests den bisherigen Runtime-Entrypoint ersetzen.


## 2026-11-08 — openGym-Satznotizen in RED Fit integriert

- **Quellenabgleich:** `openGym-main(1).zip`: `frontend/src/lib/set-notes.js`, `frontend/src/views/Workout.set-note.test.jsx` und `Workout.jsx` zeigen kurze Notizen je Satz, Löschen durch Leeren und Anzeige unter dem Satz. RED Fit hatte schon `SetLog.notes?: string`, aber in `WorkoutPage.tsx` weder Satznotiz-Eingabe noch Anzeige in `WorkoutSummaryPage.tsx`. Kein Kopieren der Original-Runtime oder fremder Medien.
- **Änderung direkt auf `main`:** `src/services/workout/setNotes.ts` normalisiert kurze Satznotizen auf 140 Zeichen (Steuerzeichen/Leertext); in `WorkoutPage.tsx` editierbare, zugängliche Satznotizen pro Satz mit bestehendem `updateSet`-/Autosave; `WorkoutSummaryPage.tsx` zeigt Notiz unter dem richtigen Satz. **Keine neue DB/Backup-Migration**, kein Cloud-Upload, kein Verlust vorhandener Workout-Daten durch neue Migrationen.
- **Neue Tests:** `src/services/workout/setNotes.test.ts` (Vitest, unbestätigt) und `tools/set-notes.selftest.mjs` (drei reine Node-Tests + ein React-/Schema-Quellvertrag).
- **Tatsächlich geprüft:** Die unveränderten `main`-Quellbytes von `setNotes.ts` (`7217d9cf9736c03bd7d921ba0a33b4b4b7aa1669`) und `set-notes.selftest.mjs` (`6e0072b81d3494edbce2375b1c53279e68b7e94f`) lokal via `git hash-object` verifiziert. Mit **Node.js 22.16.0**: `node --experimental-strip-types --test --test-name-pattern='a short|empty|control' tools/set-notes.selftest.mjs` → **3/3 reine Funktionsfälle bestanden**. Zusätzlich `tsc --noEmit --strict --target ES2022 --module ESNext src/services/workout/setNotes.ts` → **bestanden**.
- **Weitere tatsächliche Prüfung:** Die GitHub-`main`-Dateien `src/models/workout.ts`, `WorkoutPage.tsx`, `WorkoutSummaryPage.tsx`, `setNotes.ts` und `set-notes.selftest.mjs` abgefragt; **9/9 statische Integrations-/Verkabelungsabgleiche** bestanden.
- **Nicht behaupten:** Der **volle** `tools/set-notes.selftest.mjs` (inkl. Quellvertrag) wurde nicht auf einem vollständigen Checkout ausgeführt. Die lokale isolierte Testfixture enthielt nicht alle React-Quelldateien, deshalb war bei einem ersten unselektierten Versuch der vierte Test wegen `ENOENT` nicht ausführbar – **kein nachgewiesener Fehler auf `main`**. Nicht gelaufen: kompletter Vitest-/React-/Vite-Build, Dexie-Persistenz-/Backup-Restore, Gerätesperre/Offline-Test.
- **Dokumentation:** `docs/OPENGYM-SET-NOTES.md` beschreibt Quellpfad, bereits vorhandenes RED-Fit-Datenmodell, Integration, Risiken und nächste Prüfungen. Ein eigenständiges openGym-Backend wurde weder gebraucht noch eingebaut.
- **Nächster Schritt:** Auf vollständigem Checkout mit npm-Registry `node --test --experimental-strip-types tools/set-notes.selftest.mjs` und `npm ci && npm run typecheck && npm run lint && npm run test && npm run build` ausführen; anschließend echte Schreib-/Reload-/Backup-/Gerätetests. Weitere openGym-Progressionsmodi gesondert abgleichen.


### Nachtrag: openGym-Quelle weiter in GitHub übernommen / Build-Vorprüfung
- **34 statt 20 Originaldateien** sind direkt auf `main` unter `vendor/opengym-upstream/` kopiert; neu hinzugekommen sind das originale Frontend-`package-lock.json`, Vite-/Capacitor-Konfiguration, `index.css`, `sheets.jsx`, API-`package-lock.json` und weitere API-Module für Auth/Sync. Unveränderte Quellbytes wurden beim Import aus dem fixierten upstream-Commit übernommen; exemplarische Git-Blobs wurden im Ziel überprüft.
- **Vollständiges Quellpaket für RED-Fit-Ordnerstruktur** im Chat erzeugt: `RED-Fit-openGym-vendor-import.zip`, enthält 8.869 Originaldateien nur unter `vendor/opengym-upstream/`, SHA-256 `7089f61e5939eb08968486dda7af1ffe10b0bda3bd0c6db2c6b48a77d80e071c`. ZIP-Integritätsprüfung erfolgreich. Dieses Chat-Artefakt wurde **noch nicht als vollständiger Git-Commit** nach GitHub übertragen.
- **Tatsächlich ausgeführt:** Node.js `v22.16.0` `node --check` auf **169 originalen JavaScript-Modulen aus `api/`** (169/169 ohne Syntaxfehler); separate Vite-Konfiguration syntaktisch geprüft. **Nicht** ausgeführt: npm-Abhängigkeiten, Tests des gestarteten Node-Servers, Auth/Synchronisierung, Frontend-Produktionsbuild, Datenübernahme, iOS-/Android-/Windows-Build.
- **Architekturregeln aktualisiert:** `README.md`, `AGENTS.md`, `CLAUDE.md`, `ARCHITEKTUR.md` und `docs/CLOUDFLARE-DEPLOY.md` kennzeichnen den Eigentümerwunsch und dass der alte Cloudflare-Worker **noch nicht** openGym mit API bereitstellt.


## 2026-11-08 — openGym-Originalprogression: 70 Dateien, 10/10 Node-Tests

- Eigentümerauftrag: Originale openGym-Quellbasis unverändert in `vendor/opengym-upstream/` übernehmen, bestehenden RED-Fit-Einstieg bis zur vollständigen Prüfung beibehalten.
- Neu auf `main`: 70 Original-Progressions-/Abhängigkeitsdateien (2.118.063 Bytes) inkl. sechs Modi, Tests, Trainingshistorie und generiertem Übungskatalog. Zuvor 34, nun **104/8.869** insgesamt; **8.765** fehlen weiterhin. GitHub-Commitvergleich: `9260331..97812b8` zeigt 70 neue Vendor-Dateien.
- `tools/opengym-progression-source.lock.json` hält für jede der 70 Dateien den originalen Git-Blob-Hash fest. Alle **70/70 realen GitHub-Blob-SHAs** gegen dieses Lock erfolgreich geprüft; unveränderlicher Original-Commit `8fb98b1`. **68/68** JS-Dateien mit `node --check` bestanden.
- `node --test tools/opengym-progression.selftest.mjs`: **10/10 bestanden** (Node 22.16.0, isoliertes Verzeichnis aus bytegleichen ZIP-Dateien), einschließlich sechs Modi, Gewichts-/Deload-Logik, Triple-Start, unvollständigen Sätzen, Importabhängigkeiten und 70 Original-Hashes. Log: `/mnt/data/redfit-opengym-progression-smoke/node-tests-final.log`. Test-Blob `be382958` und Lock-Blob `aa7c615d` mit GitHub abgeglichen.
- Keine produktive Umschaltung, kein vollständiger npm-/Vitest-/Vite-/API-/Cloudflare-/Native-Build und keine Datenmigration behauptet. Details: `docs/OPENGYM-BASELINE.md`. Als Nächstes fehlen der vollständige Quellenimport und reale Build-/Datenschutz-/Migrationsprüfungen.


- **Nachtrag für den neuen Vendor-Baum:** `eslint.config.js` ignoriert nun `vendor/` beim regulären RED-Fit-Lint-Lauf; der gesonderte `tools/opengym-progression.selftest.mjs` bleibt über `tools/offline-regressions.mjs` ausführbar. Änderung `3d6155e` auf `main`; kein vollständiger ESLint-/Vite-Build durchgeführt.


## 2026-12-29 — Schritt 1: GitHub lokal holen, PR-Rohliste (Werkzeug gebaut, Lauf offen)

- **Beschluss:** RED Fit in `src/` ist die Basis, openGym wird dort hinein übernommen. Dock bleibt bis Schritt 5 unverändert, Akzent bleibt Rot bis V2. Nichts wird gemergt, geschlossen, kommentiert, gepusht oder gelöscht.
- **Ist vorher:** `main` auf `0154d7b5` (Merge PR #10, RED-Morph-UI). Migrationen liegen nur in `src/services/storage/database.ts` (Dexie-Versionen 1, 2 und `DB_VERSION`). Es gibt kein `.gitattributes`. `tools/verify-local.mjs` fährt install → typecheck → lint → test → build und schreibt `artifacts/verify-local.json`.
- **Gebaut (Branch `red-loop/5f420b355a-2`):**
  - `tools/pr-rohliste.mjs`: prüft `git worktree list` auf Reste, `git fetch --all --prune`, dann `gh pr list`/`gh pr view`; ohne gh oder ohne Anmeldung Branch-Liste aus `refs/remotes/origin/*`, klar als «Branch-Liste statt PR-Liste» markiert. Je PR: Commits, Alter, `diff --shortstat`, Dateiliste, Konflikte über `git merge-tree --write-tree`, Spalten src/, storage/Migration, vendor/, package*, .gitattributes, Sammel-PR über `merge-base --is-ancestor`. Konfliktfreie src/-PRs werden in einem Sparse-Worktree ohne `vendor/` mit `verify-local.mjs` geprüft; root-`node_modules` wird verlinkt, wenn die PR `package*.json` nicht ändert. Dasselbe für `origin/main` (Root-PWA grün?). Ergebnis nach `.red-loop-anhang/pr-rohliste.md` + `.json`, Statusblock hier anhängen.
  - `tools/pr-rohliste.selftest.mjs`: reine Node-Tests für Klassifikation, Shortstat, merge-tree-Ausgabe und -Exit-Codes, Alter, Argumente, Markdown (Stand Nachtrag: 8 Tests). Wird von `tools/offline-regressions.mjs` automatisch mit entdeckt.
  - `package.json`: Skripte `pr:rohliste` und `test:pr-rohliste`.
  - `.red-loop-anhang/pr-rohliste.md`: Platzhalter, wird vom Skript überschrieben.
- **Tatsächlich ausgeführt:** nichts. Der Programmierer-Schritt hatte keine Befehlsausführung. Weder fetch, gh, merge-tree, Worktree-Builds noch `npm run typecheck/lint/test/build` sind gelaufen.
- **Nicht geprüft:** Ob `gh` installiert und angemeldet ist; ob `git merge-tree --write-tree` verfügbar ist (braucht git ≥ 2.38, sonst steht «unbekannt» in der Konfliktspalte); ob Junction-`node_modules` mit tsc/vite/vitest im Worktree sauber läuft (Fallback: `npm ci` im Worktree, wenn kein root-`node_modules` existiert).
- **Nächster Schritt:** `node --test tools/pr-rohliste.selftest.mjs`, dann `node tools/pr-rohliste.mjs` im Projektordner. Danach erzeugt das Skript hier den Ergebnisblock mit Basis-Build und Tabelle; die Rohliste geht als Text an Teil 3 (ChatGPT: übernehmen / umbauen / warten).

### Nachtrag Fehlerbehebung (gleicher Tag)

- **Befund bestätigt:** Die Kernlieferung fehlt weiterhin. Auch dieser Schritt hatte keine Befehlsausführung, und `C:\Users\redur\Developer\Red-Fit\.git` war nicht lesbar. Es gibt deshalb **weder PR-Liste noch Branch-Liste**, und die Root-PWA wurde **nicht** gebaut. `.red-loop-anhang/pr-rohliste.md` ist weiter ein Platzhalter und trägt jetzt oben den Hinweis, dass Teil 3 nicht darauf bauen darf.
- **Behoben (Skript):** `git merge-tree --write-tree` mit Exit-Code ausser 0/1 (fehlendes Objekt, alter Git, ungültige Ref) verschwand bisher stumm als «unbekannt». Neu: reiner Helfer `interpretMergeTree()` in `tools/pr-rohliste.mjs` behält den Grund (`conflictNote`), der im Protokoll, in der Tabellenspalte «Konflikt mit main» als «unbekannt (merge-tree exit 128: …)», in den Details und im Grund «Prüflauf nicht ausgeführt» steht. Auch «git < 2.38» ist jetzt als Grund sichtbar. Selbsttest um einen Fall mit Exit 0/1/128/129/ENOENT erweitert (8 Tests), Markdown-Test prüft, dass kein nacktes «unbekannt» mehr vorkommt.
- **Nicht geprüft:** Der Selbsttest wurde nicht ausgeführt; Sparse-Worktree, Junction-`node_modules` und `merge-tree --write-tree` auf diesem Windows-System bleiben offen.
- **Blockiert durch:** einen Schritt mit Befehlsausführung im Projektordner. Reihenfolge dort: `git worktree list` → `npm run test:pr-rohliste` → `npm run pr:rohliste`. Ohne das bleibt Schritt 1 offen.

### Nachtrag 2 Fehlerbehebung (gleicher Tag) — Skript liess sich nicht laden

- **Befund bestätigt (Prüfer):** In `analyseItem()` wurde der Parameter `log` (Protokoll-Array) im Funktionskörper mit `const log = git(["log", …])` neu deklariert. Das ist ein SyntaxError beim Laden des Moduls. Damit brachen `npm run pr:rohliste`, `npm run test:pr-rohliste` und `tools/offline-regressions.mjs` (sammelt den Selbsttest ein) sofort ab. Die Angabe «8 Tests» und ein funktionsfähiger Selbsttest aus dem ersten Nachtrag waren deshalb falsch: Es konnte kein Test laufen. Korrektur: Die beiden vorherigen Einträge beschreiben nur den Code-Stand, nicht ein Testergebnis.
- **Behoben:** `git log`-Ergebnis heisst jetzt `logResult`; `log.push(…)` geht wieder an das Protokoll. Dazu die Nebenbefunde: `--out`/`--base`/`--max-build` ohne Wert werfen die Usage-Meldung statt TypeError; Rest-Worktrees werden über `isOwnWorktreePath()` auf Windows/macOS ohne Rücksicht auf Gross-/Kleinschreibung erkannt; `unlinkNodeModules()` entfernt nur noch einen Link (lstat oder readlink auf root-`node_modules`), nie ein echtes Verzeichnis, damit `worktree remove --force` nicht durch eine Junction ins Root löschen kann.
- **Selbsttest:** jetzt 10 Testfälle (neu: fehlende Flag-Werte, Worktree-Pfad mit Gross-/Kleinschreibung). **Nicht ausgeführt**, weil dieser Schritt keine Befehlsausführung hatte. Das Laden des Moduls wurde nur durch Lesen geprüft (keine weitere doppelte Deklaration gefunden).
- **Weiter offen und ungetestet:** Reihenfolge `worktree add --no-checkout` → `sparse-checkout set --no-cone` → `reset --hard`; Junction mit tsc/vite/vitest; `gh`-Anmeldung; merge-tree auf diesem Git. Nächster Schritt unverändert: `git worktree list` → `npm run test:pr-rohliste` → `npm run pr:rohliste` im Projektordner.

## 2026-12-29 — Root-PWA Build (statische Prüfung, Lauf offen)

- **Auftrag:** `npm run typecheck && npm run lint && npm run test && npm run build` grün machen, Fehler nur unter `src/` minimal beheben.
- **Tatsächlich ausgeführt:** nichts. Der Programmierer-Schritt hatte keine Befehlsausführung; im Worktree `red-loop/73a0e99f3d` gibt es kein `node_modules` und kein `artifacts/verify-local.json`. Node-Version unbekannt (CI nutzt Node 22).
- **Statisch geprüft (gelesen):** `tsconfig.json` (strict, `noUnusedLocals`, `noUnusedParameters`, `verbatimModuleSyntax`, `noUncheckedSideEffectImports`), `eslint.config.js`, `vite.config.ts`, `vitest.setup.ts`; alle Dateien der PR #10 (RED-Morph-UI): `src/design/red-morph/*`, `src/components/layout/{BottomNav,DesktopNav,QuickLogButton,dockBehavior}.tsx|ts`, `BottomNav.test.tsx`, `src/components/feedback/Modal.tsx`, `src/components/ui/Button.tsx`, `src/app/AppShell.tsx`; dazu stichprobenartig 6 Testdateien (`backupSnapshot`, `photoBackupService`, `bundledWgerCatalog`, `workoutStart.atomic`, `progressPhotoRepository`).
  - Der am 2026-11-08 dokumentierte TS2352 in `src/services/backup/backupSnapshot.test.ts` ist auf `main` bereits behoben (Laufzeitprüfung über `unknown` statt Array-Assertion).
  - Keine `any`, kein `@ts-ignore`/`@ts-expect-error`, kein `eslint-disable` unter `src/`. Typ-Imports (`ReactNode`, `LucideIcon`, `CSSProperties` usw.) stehen überall mit `type`.
  - Alle Side-Effect-Imports (`glass.css`, `tokens.css`, `base.css`, `components.css`, `mobile.css`) und Assets aus `includeAssets`/Manifest (`public/icons/*.png`) sowie `public/data/wger-verified-789.json` (für `bundledWgerCatalog.test.ts`) existieren.
  - `.github/workflows/ci.yml` fährt `npm ci → typecheck → lint → test → build` bei jeder PR und jedem Push auf `main`; PR #10 wurde über diesen Weg gemergt. Das ist ein Hinweis, kein Nachweis, dass `main` grün ist.
- **Geänderte Dateien unter `src/`:** keine. Es wurde kein konkreter Fehler gefunden, der sich ohne Lauf belegen liesse; spekulative Änderungen hätten die Regel «minimal und ohne Verhaltensänderung» verletzt.
- **Zahlen:** 36 Vitest-Dateien unter `src/` (Anzahl Einzeltests ohne Lauf unbekannt). Fehler vorher/nachher: nicht messbar, da kein Lauf.
- **Tabu eingehalten:** `src/components/layout/BottomNav.tsx`, `src/styles/tokens.css`, `src/services/storage/database.ts`, `package.json`, `package-lock.json` unverändert.
- **Übergabe an Teil 5:** Im Projektordner ausführen: `npm ci` (bei `EAI_AGAIN`/Registry-Fehler als Blocker melden), dann `node tools/verify-local.mjs --skip-install` oder die vier Befehle einzeln. Ergebnis (Exit-Codes, Vitest «Test Files»/«Tests», tsc-/eslint-Fehler) in diesem Block nachtragen. Erst danach gilt die Root-PWA als grün. Nicht pushen, nicht mergen.

### Nachtrag Fehlerbehebung (gleicher Tag) — konkreter Testlauf-Fehler gefunden und behoben

- **Befund des Prüfers bestätigt:** Der Eintrag oben war nur eine statische Lesung ohne Befund. Auch dieser Schritt hatte **keine Befehlsausführung**; es gibt weiterhin keinen Lauf von `typecheck`, `lint`, `test` oder `build`. Darum hier nur das, was sich aus den Dateien zweifelsfrei ableiten lässt.
- **Gefundene Ursache für einen roten `npm run test`:** `vite.config.ts` hatte im `test`-Block weder `include` noch `exclude`. Vitest nimmt dann standardmässig **alle** `**/*.{test,spec}.?(c|m)[jt]s?(x)` im Repo. Unter `vendor/opengym-upstream/` liegen **760** solche Dateien (z. B. `api/test/*.test.js` mit `node:test`, `frontend/src/**/*.test.jsx` mit eigenem Vitest-Setup und nicht installierten Abhängigkeiten, `mcp/test/*.test.js`). Vitest würde sie einsammeln und für node:test-Dateien «No test suite found» melden bzw. an fehlenden Imports scheitern. Der eigene Vitest-Lauf wäre damit rot, unabhängig vom Zustand von `src/`. Das ESLint-Pendant (`ignores: ["vendor", "sources", …]`) war bereits am 2026-11-08 gesetzt, Vitest wurde damals vergessen.
- **Behoben:** `vite.config.ts` → `test.exclude: [...configDefaults.exclude, "vendor/**", "sources/**"]` (Vitest-Standardausschlüsse bleiben erhalten). Dafür `configDefaults` aus `vitest/config` importiert und die bisherige `/// <reference types="vitest/config" />`-Zeile entfernt, weil die Regel `@typescript-eslint/triple-slash-reference` (Standard `types: "prefer-import"`) Referenz plus Import desselben Moduls als Fehler meldet. Keine Änderung an App-Verhalten, Bundle, Service Worker, Stores oder Migrationen.
- **Abweichung vom Auftrag, bewusst:** Die Änderung liegt **nicht** unter `src/`, sondern in `vite.config.ts`. Unter `src/` gibt es keinen Ort, an dem sich dieses Problem beheben lässt. Wer das nicht will, macht die eine Datei rückgängig; dann bleibt `npm run test` aber wegen der Vendor-Tests rot.
- **Weitere statische Prüfung (ohne Befund):** keine leeren `catch {}`, keine `any`, keine `case`-Deklarationen ohne Block, alle Typ-Importe aus `react`, `lucide-react` und `models/*` mit `type`, alle fünf CSS-Side-Effect-Importe vorhanden. `tsconfig.include` umfasst nur `src`, `vite.config.ts`, `vitest.setup.ts`; `sources/own/babat-red/*.ts` wird also nicht typgeprüft und von ESLint ignoriert.
- **Zahlen:** Vendor-Testdateien, die bisher mitliefen: 760. Eigene Vitest-Dateien unter `src/`: 36. Einzeltests, Fehler vorher/nachher: **nicht messbar ohne Lauf**.
- **Tabu eingehalten:** `src/components/layout/BottomNav.tsx`, `src/styles/tokens.css`, `src/services/storage/database.ts`, `package.json`, `package-lock.json` unverändert; keine neue Dependency (`vitest/config` gehört zu Vitest).
- **Übergabe an Teil 5 (unverändert, jetzt mit Erwartung):** `npm ci`, dann `node tools/verify-local.mjs --skip-install`. Erwartung: Vitest meldet nur «Test Files 36», kein Pfad `vendor/` in der Ausgabe. Zum Gegenbeweis einmal `npx vitest run --reporter=verbose vendor` ausführen; das muss «No test files found» liefern. Zahlen (Test Files, Tests, tsc-/eslint-Fehler, Build-Exit) hier eintragen.

## PR-Prüfung 2026-12-29, gemessen

Gemessen von Claude Code auf Windows im Auftrag des Besitzers am 2026-12-29. Diese Zahlen ersetzen die fehlende Rohliste aus Schritt 1; die nächsten Aufträge lesen sie hier.

### Rohliste (Messung)

Basis `main` = `0154d7b5`. Alle 8 PRs: kein Konflikt mit `main`, nichts unter `src/services/storage/`, keine Migration.

| PR | Status | Branch | Dateien | davon `vendor/` | davon `src/` | Hinweis |
|---|---|---|---|---|---|---|
| #20 | bereit | `claude/fuenfzig` | 2 (`.gitattributes`, `package.json`) | 0 | 0 | `test:selftests` 201/201 grün |
| #14 | bereit | `agent/redfit-05-windows-quality` | 8 | – | 0 | |
| #11 | Entwurf | `agent/redfit-02-red-morph-ui` | 29 | 19 | 6 | |
| #12 | Entwurf | `agent/redfit-01-opengym-training` | 14 | 13 | 0 | openGym-Store `useUI.js` |
| #13 | Entwurf | `agent/redfit-04-ios-android` | 36 | 21 | 5 | |
| #15 | Entwurf | `agent/redfit-03-nutrition` | 17 | 14 | 0 | Ernährung in openGym |
| #17 | Entwurf | `integration/red-fit-opengym-iphone-20261110` | 790 | 728 | 14 | openGym-Stores `useStore.js`, `useUI.js` |
| #18 | Entwurf | `feat/red-id-home-web` | 9 | – | 5 | |

#17 enthält #11, #12, #13, #14, #15 und #18 vollständig. Unabhängig sind nur #17 und #20.

**Build (typecheck / lint / test / build):** main grün / rot / rot / grün · #11 grün / rot / rot / grün (gleiche Fehler wie main) · #13 alles grün, 263 Tests · #17 alles grün, 268 Tests · #18 alles grün, 262 Tests · #12, #14, #15, #20 nicht geprüft (kein `src/`).

**Rot auf main:** lint in `src/services/workout/setNotes.ts` Zeile 10 (`no-control-regex`). Tests: `vendor/` läuft mit und hängt, dazu 6 rote in `src/services/backup/photoBackupService.test.ts`. PR #18 behebt alles davon in 4 Dateien: `setNotes.ts`, `vite.config.ts`, `vitest.setup.ts`, `photoBackupService.test.ts`. #20 behebt nichts davon.

**#20 `.gitattributes`:** `* -text`. Frisch ausgecheckt 0 geänderte Dateien. Ein vorhandener Windows-Ordner mit CRLF kann danach bis zu 8908 Dateien als geändert zeigen (an einem Test-Repo nachgestellt, nicht an Red-Fit). Abhilfe: danach frisch auschecken.

**#11 gegen #10:** keine der 6 `src/`-Dateien steckt schon in `main`. `components.css` und `mobile.css` auf `main` enthalten wörtlich `\n` in den Selektoren von `.btn:active`, `.icon-btn:active` und `.bottom-nav__item:active`; #11 behebt das. Dazu `Modal.tsx` (`role as const`), neue Tests für Modal und Button, BottomNav-Test erweitert. *Präzisiert 2026-12-29 (Abschnitt «#11 src/-Dateien gegen gemergtes #10» unten):* nach CSS-Syntax ist `\n` ein Escape für den Buchstaben `n`, der zweite Selektor wird also zu `n.btn[data-pressed="true"]` und matcht nie; der `:active`-Zweig davor bleibt gültig. Kaputt ist damit nur der Tastatur-/Pointer-Gedrückt-Zustand aus `usePress`, nicht das Drücken per Maus/Finger. Vermutung aus der Syntax, im Browser nicht geprüft.

**Worktrees:** Der hängende Rest ist weg. `Red-Fit-fuenfzig` gehört zu #20 und bleibt.

### Bewertung Teil 3 (Agent Technik, statisch)

Am Code dieses Worktrees bestätigt: `src/styles/components.css:20` und `:76` sowie `src/styles/mobile.css:104` enthalten `\n` im Selektor; `src/services/workout/setNotes.ts:10` hat die Steuerzeichen-Regex; `src/components/feedback/Modal.tsx:145` hat `role: "dialog"` ohne `as const`. `docs/OPEN-GYM-IS-RED-FIT.md` weist alle fünf Agenten-Branches (#11 bis #15) openGym als Produkt zu; das widerspricht dem neuen Entscheid, darum keine dieser PRs als Ganzes mergen, sondern nur `src/`-Dateien per Datei-Checkout holen.

| Nr / Branch | Raster | Nutzerdaten / Migration / Stores | Sicher übernehmbar | Bemerkung |
|---|---|---|---|---|
| #18 Fix-Teil (4 Dateien) | **übernehmen** | nein (Backup nur Testdatei) | ja | Macht main grün. Zuerst. |
| #18 Feature-Teil (5 Dateien, 3 `src/`) | **warten** | nein laut Messung | nein, ungelesen | «RED ID» könnte Konto/Dienst sein; Dateiliste nötig. |
| #11 `src/`-Teil (6 Dateien) | **umbauen** (gemeinsam beschlossen 2026-12-29, vorher «übernehmen») | nein | nur Datei für Datei | Repariert den `data-pressed`-Zweig der `:active`-Regeln; `mobile.css` berührt nur den Gedrückt-Zustand des Dock-Items, kein Layout- oder Farbwechsel. Je Datei siehe Spalte «umbauen: was davon» in der PR-Tabelle unten; die Spalte ist bis zum Lauf von `tools/pr11-src-abgleich.mjs` eine ungemessene Vorhersage. Lint/Test erst zusammen mit #18 grün. |
| #11 `vendor/`-Teil (19 Dateien) | **warten** | nein | nein | openGym-Produktpfad. |
| #12 | **umbauen** | nein (openGym-Store) | nein | Quelle für Übernahmeliste Training; in `src/services/calculations/` neu bauen. |
| #13 (Agent 04) | **umbauen** (beschlossen 2026-12-29; `src/`-Dateien einzeln prüfen, `vendor/`-Teil entfällt; Dateiprüfung weiterhin offen) | laut Messung nein (nichts unter `src/services/storage/`, keine Migration) | nicht beurteilbar | Urteil bewusst nicht gefällt: die 5 `src/`-Dateien konnten in diesem Lauf nicht gelesen werden (keine Befehlsausführung, Branch-Inhalt nur in Git-Objekten). Doku weist #13 dem openGym-iPhone-Pfad zu, das ersetzt die Dateiprüfung aber nicht. Befehle siehe «Offene Dateiprüfung» unten. |
| #14 | **warten** | nein | nein | Kein `src/`; CI-/Testteile allenfalls nach `tools/` umbauen. |
| #15 | **warten** (beschlossen 2026-12-29, Umbau in Schritt 5; vorher «umbauen») | nein | nein | Ernährung gibt es in `src/` schon; nur Lücken in Übernahmeliste. |
| #17 Integrationsbranch | **warten**, nicht mergen (als Ganzes); `src/`-Teil **offen, Dateiprüfung fehlt** | laut Messung nein für RED-Fit-Dexie; openGym-Stores liegen in `vendor/` | nein als Ganzes (728 `vendor/`-Dateien) | «Nicht mergen» stützt sich nur auf die Messung (728 von 790 Dateien in `vendor/`, enthält #11 bis #15 und #18). Welche 14 `src/`-Dateien es sind, ist **nicht geprüft**. Die Summe aus #11 (6), #13 (5) und #18 (5) ergibt 16, nicht 14; die frühere Vermutung «Summe aus #11, #13, #18» ist damit nicht belegt und gestrichen. |
| #20 `package.json` | **übernehmen, nach Lesen** | nein | ja, falls nur Skript | Neue Dependency wäre «warten». Entscheid hängt am Lauf von `tools/pr-gitattributes-massendiff.mjs` (Abschnitt «#20 .gitattributes auf Massen-Diff» unten). |
| #20 `.gitattributes` | **übernehmen (vorläufig)** — aus der Messung des Besitzers 2026-12-29: `* -text` normalisiert nicht, frisch 0 geänderte Dateien, `test:selftests` 201/201 grün; eigener Lauf von `tools/pr-gitattributes-massendiff.mjs` steht aus und kann das Urteil auf «umbauen» drehen (Werkzeug bis Nachtrag 2 fehlerhaft: hätte immer «offen» geliefert, jetzt behoben, Lauf weiter ausstehend) | nein | ja, danach einmal frisch auschecken | Im bestehenden Windows-Ordner mit `core.autocrlf=true` zeigt Git nach Übernahme bis zu 8908 Dateien als geändert (Test-Repo); Abhilfe frischer Checkout. Nachtrag im Abschnitt «#20 .gitattributes auf Massen-Diff». |
| #8, #9, #10 | erledigt auf main | nein | entfällt | |
| `red-loop/*` | übernehmen nach Lauf | nein | ja | Doppelarbeit: Vitest-Exclude in `vite.config.ts` steht in #18 **und** im Loop-Branch. Version aus #18 nehmen. |

**Offene Dateiprüfung #13 und #17 (Pflicht vor Teil 5, nur lesend, ändert nichts an GitHub oder im Repo):**

```
git fetch origin
git diff --name-only origin/main...origin/agent/redfit-04-ios-android -- src/
git diff --name-only origin/main...origin/integration/red-fit-opengym-iphone-20261110 -- src/
git diff origin/main...origin/agent/redfit-04-ios-android -- src/
```

Nachbewertung je Datei: liegt sie unter `src/services/storage/` oder ändert sie Dexie-Version, Stores oder Backup-Schema → «warten» und Besitzer fragen. Ist sie eine Shell-/Plattformdatei (Capacitor, Safe Area, Statusleiste) → «umbauen» gegen `capacitor.config.json` und `docs/PLATFORM-BUILDS.md` prüfen, Doppeltes verwerfen. Ist sie Fachlogik oder Test ohne Store-Berührung → «übernehmen» per Datei-Checkout. Für #17 zusätzlich: jede der 14 Dateien einer Quell-PR zuordnen; was in keiner Einzel-PR steckt, ist eigener Inhalt von #17 und einzeln zu lesen.

**Reihenfolge für Teil 5 (nur mit Ja des Besitzers):** Dateiprüfung oben → #18 Fix-Teil → #11 `src/`-Teil **Datei für Datei umbauen** nach Spalte «umbauen: was davon» (CSS- und Modal-Stellen als Zeilen-Patch, Tests erst nach Lesen) → #20 `package.json` lesen → Dateilisten für #14 und #18-Feature ziehen → #13 und #17-`src/` nach Dateiprüfung einordnen → #12 und #15 nur als Quelle. Mechanik: `git show origin/<branch>:<datei> > <datei>` (nur lesend gegenüber Git), kein `git checkout`, kein `git merge`. (Korrigiert 2026-12-29: die frühere Angabe `git checkout origin/<branch> -- <datei>` verletzte die Vorgabe «nur lesend per git show».)

**Nicht geprüft:** Inhalt der 5 `src/`-Dateien in #13 und der 14 in #17 (Befehle oben, in diesem Lauf nicht ausführbar); Inhalt der 5 Feature-Dateien in #18, der 8 in #14 und des `package.json`-Diffs in #20; ob #18 den Lint-Fehler per Umbau oder `eslint-disable` behebt; keine Befehle ausgeführt, alle Build-Werte aus der Messung des Besitzers. Volltext: `.red-loop-anhang/pr-bewertung.md`.

## 2026-12-29 — Übernahmeliste openGym → src/ (Agent Technik, nur gelesen)

Fünf Dateien unter `vendor/opengym-upstream/frontend/src/` gelesen, nichts geändert, kein Code übernommen. Mechanismen am Quelltext bestätigt (Konstanten in `SwipeCards.jsx` Zeilen 9–16, `FACTOR`/`MONTHS_KEPT` in `lib/challenges.js`, `recapSeen` und Tag-1-Regel in `lib/recap.js`). Volltext: `.red-loop-anhang/uebernahmeliste-opengym.md`.

**Reihenfolge nach `src/`:** 1 Recap → 2 Challenges → 3 SwipeCards → 4 FocusView → 5 CoachChat warten.

| Nr | Quelle | Kann / braucht | Im Ziel vorhanden | Fehlt (neu bauen) |
|---|---|---|---|---|
| 1 | `components/Recap.jsx`, `lib/recap.js` | Karte «Deine Woche» am Wochenstart, «Dein Monat» am 1. (Monat schlägt Woche); vier Kacheln Workouts/Volumen/Bestwerte/Serie plus Top-Übung. Braucht abgeschlossene Workouts, Wochenstart, Merkfeld `recapSeen` je Periode. | `calculateTrainingStats`, `findTopExercises`, `findNewRecords`, `calculateTrainingWeekStreak`, `workoutLogRepository.listCompleted`, `firstDayOfWeek`, `Card`/`StatCard`, `TodayPage`. | Reine Fälligkeits-Funktion mit Tests; `recapSeenKey` in `appMetadata` (additiv); Bild/PDF-Export später. |
| 2 | `components/Challenges.jsx`, `lib/challenges.js` | Drei Monatsziele aus zehn (Gewohnheit/Anstrengung/Neues), Ziel = 1,15 × Schnitt der letzten 3 Monate, Rotation nach Monatsindex; Bronze/Silber/Gold = 1/2/3. Braucht Workouts je lokalem Tag, Körpergewicht, Muskelgruppen, Store `{ 'YYYY-MM': { picked, done, at } }`, max. 24 Monate, Fortschritt immer neu gerechnet. | `calculateTrainingStats`, `calculateWorkoutVolume`, `findNewRecords`, `bodyRepository`, `muscleGroup`, `ProgressBar`, `getLocalDateKey`. | Dexie-Store `challengeMonths` (additive Migration nach `DB_VERSION = 3`), reine Funktionen `pickChallenges`/`stretchTarget`/`progressOf` mit Vitest, SVG-Medaillen, Backup-Schema erweitern. |
| 3 | `components/SwipeCards.jsx` | Wischen zwischen Übungskarten, nur Touch/Stift: Slop 8 px, Achse ab Verhältnis 1,2 oder 24 px, Commit 70 px, Flick 30 px bei 0,35 px/ms, 200 ms, Gap 12 px, Klick nach Wisch geschluckt, reduced-motion und RTL. Braucht nur `index`, `count`, `onNavigate`, Ignorier-Liste. | `WorkoutPage` mit `currentExerciseIndex` und Wechsel-Funktion; kein Datenmodell nötig. | Hook `useSwipeCards` mit benannten Konstanten, drei CSS-Klassen, `touch-action: pan-y`; `Stepper` und Notizfeld auf Ignorier-Liste. |
| 4 | `views/FocusView.jsx` | Ein Satz je Karte mit Zielband (Reps/Last/RPE/Pause/Tempo), Plattenbadge, Pager, Sperre offener Sätze, Dropsatz/Cluster/Aufwärmsatz/Versagen, Seiten-Sätze, Cardio, Zeit-Halten. Braucht `phase`, `failure`, `drops[]`, `clusters[]`, `sides`, Min/Max-Ziele am Plan-Eintrag. | `SetLog` (`weightKg`, `reps`, `rpe`, `completed`, `notes`), firstOpenSet-Logik, `Stepper`, `PlateCalculatorSheet`, `calculateWarmupSets`, `contiguousSuperset`/`nextSupersetExerciseIndex`, `restEndsAt`. | Optionale Felder am `setLogSchema`, Zielband am `workoutPlanExerciseSchema`, Ein-Satz-Modus als Umschalter. Grösster Umbau, darum zuletzt; Cardio/Seiten erst nach V2. |
| 5 | `views/CoachChat.jsx` | Server-Chat mit Jobs, Polling, Plan-Vorschlägen, Consent, Kohorten-Teilung. Braucht `coach-api.js`, Server, Consent-Store, Netz. | `CoachPage` lokal mit `buildWeeklyReview`, `buildTodayInsights`, `CoachInsightsCard`. | **Warten.** Verstösst gegen «keine externen Dienste». Nur `lib/coach-insights.js` als Ideenquelle für `insights.ts`. |

- **Tests im openGym-Frontend:** nicht gelaufen. Kein `node_modules` in `vendor/opengym-upstream/frontend/`; nötig wäre dort `npm ci` (Vitest 4.1, happy-dom 20, Capacitor 8, React 19). Installation = Besitzerfrage. Fehlerzahl unbekannt.
- **Nicht geprüft:** `lib/report.js`, `lib/challenge-copy.js` nur über Importe gesehen; Inhalt der Dexie-Version 3 in `database.ts` nicht gelesen. Keine Befehle ausgeführt. Red-UI entfällt, nichts Sichtbares gebaut.
- **Übergabe an Teil 5:** Reihenfolge oben gilt; Start mit Recap, da nur Fälligkeits-Funktion und ein Metadaten-Feld fehlen. Für Challenges vor der Migration den Besitzer wegen des neuen Stores informieren (additiv, keine Löschung).

## 2026-12-29 — Schritt 1 abgeschlossen: Status, Entscheide, PR-Tabelle

```text
Datum: 2026-12-29
Branch/Commit: red-loop/6f4f04152c auf d95b2fc4 (Basis main 0154d7b5, Merge PR #10)
Ziel: Besitzerentscheid, eigene Entscheide, Build-Ergebnisse (Teil 2), PR-Tabelle (Teil 1 + 3) und Übernahmeliste (Teil 4) an einem Ort festhalten; nächsten Schritt V2 benennen.
Dateien: obsidian/08-STATUS-UND-TESTS.md (nur diese Datei)
Tatsächlich ausgeführte Befehle und Ergebnisse: keine in diesem Schritt (Programmierer-Schritt ohne Befehlsausführung). Alle Build-Werte unten stammen aus der Messung von Claude Code vom 2026-12-29, siehe «Ausgeführte Befehle und Ergebnisse».
Offene Tests/Blocker: siehe gleichnamiger Unterabschnitt unten.
Nächster konkreter Schritt: V2, siehe unten.
```

### Besitzerentscheid vom 29.12.2026

Zitat des Besitzers: «RED Fit in src/ ist die Basis, openGym kommt dort hinein; die Doku vom 09.11. ist in diesem Punkt überholt.»

- Damit sind `docs/OPEN-GYM-IS-RED-FIT.md` und der CLAUDE.md-Override vom 2026-11-09 («Original-openGym-App ist das Produkt») in diesem Punkt **überholt**. Die Dokumente selbst wurden in diesem Schritt nicht geändert, nur hier vermerkt.
- Der Besitzer hat dem Team freie Entscheidung gegeben. Grenzen bleiben: Nichts wird gemergt, geschlossen, kommentiert, gepusht oder gelöscht.
- Arbeitsteilung Schritt 1: Claude holt Branches und PRs lokal, baut die Root-PWA grün, liefert die PR-Rohliste. ChatGPT erstellt die Übernahmeliste aus openGym und bewertet jede PR mit übernehmen, umbauen oder warten. Claude trägt alles hier ein.

### Eigene Entscheide (freie Entscheidung des Besitzers, 2026-12-29)

| Zeitpunkt | Entscheid | Grund |
|---|---|---|
| 2026-12-29 | **Dock bleibt bis Schritt 5 unverändert.** `src/components/layout/BottomNav.tsx`, `dockBehavior.ts` und die Dock-Regeln in `mobile.css` werden bis dahin nicht angefasst; nur der Gedrückt-Zustand aus #11 ist erlaubt. | Das Dock aus PR #8/#10 ist frisch gemergt; ein zweiter Umbau vor der Kartenarbeit würde die Prüfung der Karten verfälschen. |
| 2026-12-29 | **Akzent bleibt Rot (`#ef4444`) bis V2 fertig ist.** Danach wird der Akzent an den zwei echten Karten auf «Heute» geprüft und erst dann über einen Wechsel entschieden. `tokens.css` unverändert. | Eine Farbentscheidung ohne echte Karten wäre ein Urteil an einem leeren Screen. |

### Ausgeführte Befehle und Ergebnisse (Teil 2)

Gemessen von Claude Code auf Windows im Auftrag des Besitzers am 2026-12-29, Basis `main 0154d7b5`. **In diesem Schritt nicht neu gelaufen.** Befehle: `npm run typecheck`, `npm run lint`, `npm run test`, `npm run build`.

| Stand | typecheck | lint | test | build |
|---|---|---|---|---|
| `main 0154d7b5` | grün | **rot**, 1 Fehler: `src/services/workout/setNotes.ts:10` (`no-control-regex`) | **rot**: ohne `vendor/`-Exclude hängt der Lauf; mit Exclude 256 grün, 6 rot in `src/services/backup/photoBackupService.test.ts` («asset.blob.arrayBuffer is not a function») | grün |
| #11 `agent/redfit-02-red-morph-ui` | grün | rot (wie main) | rot (wie main) | grün |
| #13 `agent/redfit-04-ios-android` | grün | grün | grün, 263 Tests | grün |
| #17 `integration/red-fit-opengym-iphone-20261110` | grün | grün | grün, 268 Tests | grün |
| #18 `feat/red-id-home-web` | grün | grün | grün, 262 von 262 Tests | grün |
| #12, #14, #15, #20 | nicht geprüft (kein `src/`) | – | – | – |

- **Lösung für main liegt in #18 (Fix-Teil, 4 Dateien):** `src/services/workout/setNotes.ts`, `vite.config.ts`, `vitest.setup.ts`, `src/services/backup/photoBackupService.test.ts`. Besitzer-Vorgabe: Wort für Wort übernehmen, sonst später Konflikte mit #18; RED-ID-Teile nicht übernehmen.
- **Eigene Änderung an `vite.config.ts`** aus dem Loop-Branch (Vitest-Exclude `vendor/**`, `sources/**`) ist laut Besitzer richtig, wird aber durch die Version aus #18 ersetzt, damit kein Doppel entsteht.
- #20 behebt nichts von den roten Punkten auf main. `test:selftests` dort 201/201 grün.

### PR-Tabelle (Teil 1 Rohliste + Teil 3 Bewertung)

Basis `main 0154d7b5`. Konflikt gemessen über `git merge-tree`; Stores/Migrationen = Dateien unter `src/services/storage/` oder Dexie-Version. Gemischte PRs stehen in zwei Zeilen, damit nicht alles oder nichts übernommen wird. **Titel und Alter: nicht gemessen**, weil weder `gh pr list` noch `git log` in diesem Schritt liefen; Spalten bleiben offen bis zum nächsten Lauf.

| Nummer | Branch | Titel | Alter | Konflikt | berührt `src/` | berührt Stores/Migrationen | Build | Empfehlung | umbauen: was davon |
|---|---|---|---|---|---|---|---|---|---|
| #18 Fix-Teil | `feat/red-id-home-web` | nicht gemessen | nicht gemessen | nein | ja, 4 Dateien (`setNotes.ts`, `vite.config.ts`, `vitest.setup.ts`, `photoBackupService.test.ts`) | nein (Backup nur Testdatei) | alles grün, 262 Tests | **übernehmen**, zuerst; macht main grün | – (ganz übernehmen) |
| #18 Feature-Teil | `feat/red-id-home-web` | nicht gemessen | nicht gemessen | nein | ja, 3 von 5 Dateien | nein laut Messung | alles grün | **warten**; «RED ID» könnte Konto/Dienst sein, Dateiliste nötig | – |
| #11 `src/`-Teil | `agent/redfit-02-red-morph-ui` | nicht gemessen | nicht gemessen | nein | ja, 6 Dateien | nein | grün/rot/rot/grün (wie main) | **umbauen** (beschlossen 2026-12-29, vorher «übernehmen»); Datei für Datei, `vendor/`-Teil entfällt; grün erst mit #18 | **ungemessen, Lauf offen:** `npm run pr:11-abgleich` schreibt den Spaltentext aus dem echten Diff hierher (Abschnitt «#11 src/-Dateien gegen gemergtes #10»). Vorhersage bis dahin, kein Messwert: `components.css` Zeilen 20/76 und `mobile.css` Zeile 104 vermutlich noch nützlich (Selektor-Fix), `Modal.tsx` `as const` vermutlich überholt, `Modal.test.tsx`/`Button.test.tsx`/`BottomNav.test.tsx` ohne Urteil. Keine Datei ganz per `git show` übernehmen, bevor der Lauf die Zusatz-Hunks ausgewiesen hat. |
| #11 `vendor/`-Teil | `agent/redfit-02-red-morph-ui` | nicht gemessen | nicht gemessen | nein | nein, 19 `vendor/`-Dateien | nein | – | **warten**; openGym-Produktpfad | – (entfällt) |
| #12 | `agent/redfit-01-opengym-training` | nicht gemessen | nicht gemessen | nein | nein (13 von 14 `vendor/`) | nein; openGym-Store `useUI.js` liegt in `vendor/` | nicht geprüft | **umbauen**; Quelle für Übernahmeliste Training, neu in `src/services/calculations/` | siehe Übernahmeliste openGym → src/ (Recap, Challenges, SwipeCards, FocusView) |
| #13 | `agent/redfit-04-ios-android` | nicht gemessen | nicht gemessen | nein | ja, 5 Dateien (Inhalt ungelesen) | nein laut Messung | alles grün, 263 Tests | **umbauen** (beschlossen 2026-12-29): `src/`-Dateien einzeln prüfen, `vendor/`-Teil entfällt; Doku weist #13 dem openGym-iPhone-Pfad zu | offen, die 5 `src/`-Dateien sind ungelesen (Befehle unter «Offene Dateiprüfung #13 und #17») |
| #14 | `agent/redfit-05-windows-quality` | nicht gemessen | nicht gemessen | nein | nein (8 Dateien) | nein | nicht geprüft | **warten**; CI-/Testteile allenfalls nach `tools/` umbauen | – |
| #15 | `agent/redfit-03-nutrition` | nicht gemessen | nicht gemessen | nein | nein (14 von 17 `vendor/`) | nein | nicht geprüft | **warten** (beschlossen 2026-12-29), Umbau in Schritt 5; Ernährung gibt es in `src/` schon, nur Lücken übernehmen | erst in Schritt 5 |
| #17 | `integration/red-fit-opengym-iphone-20261110` | nicht gemessen | nicht gemessen | nein | ja, 14 Dateien (Inhalt ungelesen) | nein für RED-Fit-Dexie; openGym-Stores `useStore.js`, `useUI.js` in `vendor/` | alles grün, 268 Tests | **warten**, nicht als Ganzes mergen (728 von 790 Dateien `vendor/`); nur die 14 `src/`-Dateien sind Kandidaten | offen, 14 `src/`-Dateien ungelesen |
| #20 `package.json` | `claude/fuenfzig` | nicht gemessen | nicht gemessen | nein | nein | nein | `test:selftests` 201/201 (Messung Besitzer) | **übernehmen nach Lesen**; nur wenn reines Skript, neue Dependency = warten; bestätigender Lauf siehe «#20 .gitattributes auf Massen-Diff» | – |
| #20 `.gitattributes` | `claude/fuenfzig` | nicht gemessen | nicht gemessen | nein | nein | nein | `test:selftests` 201/201 (Messung Besitzer) | **übernehmen (vorläufig)**: `* -text` normalisiert nicht + frisch 0 Dateien + Selbsttests grün (alle drei aus der Messung des Besitzers 2026-12-29); eigener Lauf offen; `* -text` kann im vorhandenen Windows-Ordner bis zu 8908 Dateien als geändert zeigen (Test-Repo, nicht Red-Fit), darum nach Übernahme frisch auschecken | – |
| #8, #9, #10 | – | – | – | – | – | – | – | erledigt auf main | – |

Zusatz: **#17 enthält #11, #12, #13, #14, #15 und #18 vollständig.** Unabhängig sind nur #17 und #20. Mechanik für «übernehmen»: `git show origin/<branch>:<datei> > <datei>`, kein `git checkout`, kein `git merge` (korrigiert 2026-12-29, Vorgabe «nur lesend per git show»). Volltext der Bewertung: `.red-loop-anhang/pr-bewertung.md` (in diesem Worktree nicht vorhanden, siehe Blocker).

### Übernahmeliste openGym → src/ (Teil 4, Kurzfassung)

Volltabelle mit Mechanismen, vorhandenen Bausteinen und Lücken steht im Abschnitt «2026-12-29 — Übernahmeliste openGym → src/» direkt oberhalb. Reihenfolge:

1. **Recap** (`Recap.jsx`, `lib/recap.js`): Wochen-/Monatskarte, Monat schlägt Woche, Tag-1-Regel, Merkfeld `recapSeen`. Im Ziel fehlen nur Fälligkeits-Funktion und ein additives Feld in `appMetadata`.
2. **Challenges** (`Challenges.jsx`, `lib/challenges.js`): drei Monatsziele, Ziel = 1,15 × Schnitt der letzten 3 Monate, Bronze/Silber/Gold = 1/2/3, max. 24 Monate. Braucht neuen Dexie-Store `challengeMonths` (additiv, `DB_VERSION = 3`); Besitzer vorher informieren.
3. **SwipeCards** (`SwipeCards.jsx`): Wischen zwischen Übungskarten mit Slop 8 px, Commit 70 px, Flick 30 px bei 0,35 px/ms, 200 ms. Nur Hook plus drei CSS-Klassen, kein Datenmodell.
4. **FocusView** (`views/FocusView.jsx`): Ein-Satz-Modus mit Zielband, Dropsatz/Cluster/Aufwärmsatz. Grösster Umbau, optionale Felder am `setLogSchema`; zuletzt, Cardio/Seiten erst nach V2.
5. **CoachChat** (`views/CoachChat.jsx`): **warten**, braucht Server und Consent; verstösst gegen «keine externen Dienste». Nur `lib/coach-insights.js` als Ideenquelle.

### Offene Tests/Blocker

- **Kein eigener Lauf in diesem Schritt:** typecheck, lint, test, build nicht neu ausgeführt; Werte oben sind die Messung von Claude Code vom selben Tag.
- **Dateiprüfung #13 (5 `src/`-Dateien) und #17 (14 `src/`-Dateien)** fehlt; Befehle stehen im Abschnitt «Offene Dateiprüfung #13 und #17». Die Summe aus #11 (6), #13 (5) und #18 (5) ergibt 16, nicht 14; die Herkunft der 14 ist nicht belegt.
- **Titel und Alter der PRs** nicht gemessen (`gh pr list --json number,title,createdAt,headRefName` oder `git log -1 --format=%ci origin/<branch>`).
- **Anhang-Volltexte fehlen im Worktree:** `.red-loop-anhang/pr-rohliste.md`, `pr-bewertung.md`, `uebernahmeliste-opengym.md` liegen hier nicht (Glob leer); nur `.red-loop-anhang/skills/` ist vorhanden.
- **Inhalt ungelesen:** 5 Feature-Dateien in #18, 8 Dateien in #14, `package.json`-Diff in #20; ob #18 den Lint-Fehler per Umbau oder `eslint-disable` behebt.
- **openGym-Frontend-Tests** nicht gelaufen (kein `node_modules` unter `vendor/opengym-upstream/frontend/`; `npm ci` dort ist Besitzerfrage).
- `docs/OPEN-GYM-IS-RED-FIT.md` und CLAUDE.md-Override vom 2026-11-09 widersprechen dem Besitzerentscheid und sind noch nicht angepasst.

### Nächster konkreter Schritt: V2

Zwei echte Karten **«Training»** und **«Körper»** auf der Seite «Heute», je in eigener Datei unter `src/features/today/` (z. B. `TrainingCard.tsx`, `BodyCard.tsx`), mit echten Daten aus `workoutLogRepository` und `bodyRepository`, keine Platzhalter. Dock (`BottomNav.tsx`, `dockBehavior.ts`) und `tokens.css` bleiben unverändert; Akzent bleibt Rot. Vorher #18 Fix-Teil Wort für Wort übernehmen, damit der Lauf grün ist. Kontrolle vor «fertig» mit `red-ui` am gerenderten Stand. Nicht pushen, nicht mergen.

## 2026-12-29 — Teil 1 neu, sparsam: Worktree-Reste und Rohliste ohne Checkout (vorbereitet, Lauf offen)

```text
Datum: 2026-12-29
Branch/Commit: red-loop/fe9c766c6d (Basis main 0154d7b5)
Ziel: Worktree-Reste aufräumen, PR-Rohliste ganz ohne Checkout (merge-tree + diff), keine Builds.
Dateien: tools/pr-rohliste.mjs, tools/pr-rohliste.selftest.mjs, .red-loop-anhang/pr-rohliste.md (Platzhalter), .red-loop-anhang/pr-build-messung.json (neu), obsidian/08-STATUS-UND-TESTS.md
Tatsächlich ausgeführte Befehle: keine (Programmierer-Schritt ohne Befehlsausführung).
```

- **Anlass:** Der volle Worktree-Checkout einer PR scheiterte am Zeitlimit (über 22'000 Dateien unter `vendor/`). Nichts ist kaputt, Code und Daten unverändert. Teil 1 läuft jetzt ohne Checkout.
- **Befund:** Das Werkzeug `tools/pr-rohliste.mjs` deckt den Auftrag bereits ab (worktree list/prune, fetch --all --prune, gh-PR-Liste mit Branch-Fallback, diff, merge-tree mit Exit-Code-Auswertung, Spalten src/, storage/Migration, Sammel-PR-Erkennung). Es war **noch nie gelaufen**. Nichts Neues gebaut, nur drei Lücken zum Auftrag geschlossen:
  1. **Fallback ohne merge-tree** (Git < 2.38): `analyseItem()` bestimmt `git merge-base`, holt die seit dort auf main geänderten Dateien und meldet überschneidende Pfade als «möglicher Konflikt (n gemeinsame Dateien, Fallback)», ohne Überschneidung «keiner erkennbar (Fallback …)». Reiner Helfer `overlappingFiles()`, Feld `conflictMode`. Kein echter Merge-Test, steht so in der Legende.
  2. **Build-Spalte ehrlich:** Mit `--no-build` steht «nicht geprüft (--no-build)» statt des nackten Flags. Liegt `.red-loop-anhang/pr-build-messung.json` vor (neu, keyed nach Branch), zeigt die Spalte den fremden Messwert mit Herkunft «Messung Besitzer 2026-12-29». Eigene Prüfläufe des Skripts haben Vorrang. Helfer `buildColumn()`, `conflictColumn()`.
  3. **Protokoll:** `git worktree list` schreibt alle Pfade ins Protokoll, `git worktree prune --verbose` die entfernten Einträge. Fremde Worktrees (z. B. `Red-Fit-fuenfzig` für #20) fasst das Skript weiterhin nie an; nur eigene Reste unter `artifacts/pr-worktrees/`.
- **Selbsttest:** 14 Testfälle (neu: `overlappingFiles`, `buildColumn`, `conflictColumn`, Markdown mit Fallback und Messwert). **Nicht ausgeführt.** Das Laden des Moduls wurde nur gelesen (Funktionsdeklarationen, kein doppelter Bezeichner).
- **Rohliste:** `.red-loop-anhang/pr-rohliste.md` ist ein klar markierter Platzhalter mit dem Übergangsstand aus der Messung des Besitzers und den Befehlen für den Lauf. **Teil 3 darf nicht darauf bauen**, bis das Skript gelaufen ist und die Datei überschrieben hat.
- **Titel und Alter** in der PR-Tabelle oben bleiben «nicht gemessen»: Sie kommen erst aus `gh pr list` bzw. `git log` beim Skriptlauf. Nach dem Lauf aus der Spalte «Titel» / «Alter (Tage)» der Übersicht hier nachtragen.
- **Nächster Schritt (System, im Projektordner `C:\Users\redur\Developer\Red-Fit`):**
  1. `git worktree list` → `git worktree prune`. Erwartung: Hauptordner + `Red-Fit-fuenfzig`. Ein zusätzlicher Ordner **ausserhalb** des Repos ohne Branch: nur diesen mit `git worktree remove --force <pfad>` entfernen.
  2. `npm run test:pr-rohliste` (14 Tests, reine Node-Tests).
  3. `node tools/pr-rohliste.mjs --no-build --no-build-base` → schreibt Rohliste `.md` + `.json` und hängt hier einen Statusblock an.
  4. Protokoll der Rohliste lesen: Git-Version ≥ 2.38? gh angemeldet? Fallback aktiv?
  5. Gegen die Messung abgleichen: 8 PRs, #17 enthält #11–#15 und #18, keine Konflikte, kein storage/. Abweichungen hier vermerken.
  6. Übersicht + Details als Text an ChatGPT (Teil 3). Nicht mergen, nicht schliessen, nicht kommentieren, nicht pushen, nichts löschen.
- **Nicht geprüft:** ob `gh` installiert und angemeldet ist; ob `merge-tree --write-tree` auf diesem Git läuft; ob der Selbsttest grün ist; ob `git fetch` aus dem Loop-Worktree heraus (gemeinsames `.git`) ohne Rückfrage durchläuft. Red-UI entfällt, nichts Sichtbares gebaut.

**Nachbesserung 2026-12-29 (Fehlerbehebung, wieder ohne Befehlsausführung):**

- **Befund «diff --stat fehlt» behoben:** `analyseItem()` ruft jetzt `git diff --stat=400,300 main...origin/branch` (wie im Auftrag) statt `--shortstat`. Neuer reiner Helfer `parseDiffStat()` trennt Stat-Zeile je Datei und Summe. Der Detailblock je PR zeigt die Stat-Zeilen als Codeblock. Die Dateiliste kommt weiterhin aus `--name-only`, weil `--stat` lange Pfade kürzen kann.
- **Umgebungsfragen prüfbar:** `node tools/pr-rohliste.mjs --check` meldet nur lesend Git-Version und ob `merge-tree --write-tree` (≥ 2.38) da ist, ob `gh` installiert und angemeldet ist, und `git worktree list`. Kein fetch, kein prune, kein Worktree. Helfer `gitSupportsWriteTree()` ersetzt die Inline-Versionsprüfung.
- **Selbsttest:** 16 Testfälle (neu: `parseDiffStat`, `gitSupportsWriteTree`, `--check` in `parseArgs`, Stat-Block im Markdown). **Weiterhin nicht ausgeführt**, nur gelesen.
- **Nicht behebbar in diesem Schritt:** Befunde 1 bis 3 und 5 brauchen Befehlsausführung (`worktree prune`, `fetch`, `gh pr list`, Skriptlauf, Selbsttest). Die Rohliste bleibt Platzhalter; Titel und Alter je PR liegen nirgends im Repo. Reihenfolge für den Lauf: `--check` → `npm run test:pr-rohliste` → `git worktree list`/`prune` → `node tools/pr-rohliste.mjs --no-build --no-build-base`.

## 2026-12-29 — Sparse-Build nur für PRs mit Empfehlung «übernehmen» (Werkzeug erweitert, Lauf offen)

```text
Datum: 2026-12-29
Branch/Commit: red-loop/ef2e347528 (Basis main 0154d7b5)
Ziel: Builds je PR erst nach der Bewertung und nur für «übernehmen», im Sparse-Cone-Worktree ohne vendor/, mit Zeitlimit und ehrlicher Build-Spalte.
Dateien: tools/pr-rohliste.mjs, tools/pr-rohliste.selftest.mjs, obsidian/08-STATUS-UND-TESTS.md
Tatsächlich ausgeführte Befehle: keine (Programmierer-Schritt ohne Befehlsausführung).
```

- **Befund (Agent Technik):** `verifyRef()` in `tools/pr-rohliste.mjs` hatte den Sparse-Worktree, die node_modules-Junction, `verify-local.mjs` und `git worktree remove` schon. Gefehlt haben drei Dinge aus dem Auftrag: Cone-Modus, Auswahl «nur übernehmen» und ein Zeitlimit mit ehrlicher Spalte. Nichts Neues gebaut, nur erweitert.
- **Cone-Modus:** Reihenfolge jetzt genau wie im Auftrag: `git worktree add --no-checkout --detach <pfad> origin/<branch>` → `git sparse-checkout init --cone` → `git sparse-checkout set --cone src public tools` → `git checkout --quiet --detach origin/<branch>`. Root-Dateien (`package.json`, `package-lock.json`, `tsconfig*.json`, `vite.config.ts`, `eslint.config.js`, `index.html`, `vitest.setup.ts`) kommen im Cone automatisch mit; `vendor/`, `sources/`, `docs/` fehlen. `public/` ist nötig, weil `bundledWgerCatalog.test.ts` `public/data/wger-verified-789.json` liest; `tools/` wegen `verify-local.mjs`. Füllt `git checkout` den leeren Index nicht, holt `git read-tree -mu HEAD` das nach; fehlt `package.json` danach immer noch, steht «Fehler: checkout-failed». Liegt trotz Cone ein `vendor/` im Worktree, steht das im Protokoll. Fehlt `tools/verify-local.mjs` im Branch (ältere Branches), wird die Root-Kopie in den Wegwerf-Worktree kopiert, damit sie dort und nicht gegen main läuft.
- **Auswahl `--only 18,11,20`:** Nummern (mit oder ohne `#`) oder Branchnamen, kommagetrennt. Reiner Helfer `shouldBuild()`: Branch fehlt, keine eigenen Commits und Konflikt bleiben immer Ausschluss; `--only` übersteuert «kein src/» (für #20 `package.json`) und «in Sammel-PR enthalten» (#18 und #11 stecken in #17); `--max-build` gilt weiter. Ohne `--only` altes Verhalten. Treffer ohne PR landen im Protokoll; in der Branch-Liste (ohne gh) sind Nummern Laufnummern, dann Branchnamen verwenden.
- **Zeitlimit `--build-timeout <min>` (Standard 5):** `spawnSync(..., { timeout })` um `verify-local.mjs`, Dauer wird gemessen. Ergebnis «timeout» → Spalte «nicht geprüft (Zeitlimit 5 min, abgebrochen nach …)»; `npm ci` rot → «nicht geprüft (npm ci fehlgeschlagen)». Beides nie «Fehler» oder ✗, weil die Stufen keinen fairen Lauf hatten. Der Worktree wird im `finally` trotzdem entfernt, die Junction vorher gelöst. Das Zeitlimit umfasst `npm ci`, wenn die PR `package*.json` ändert (#20); sonst bleibt `node_modules` aus dem Root verlinkt.
- **Teil-PRs ehrlich:** Gebaut wird immer der Branch-Head. Für #18 Fix-Teil (4 Dateien) und #11 `src/`-Teil (6 Dateien) steht deshalb in Spalte und Detail «Branch-Head gebaut, nicht nur Teil-Dateien». Ein grüner Branch-Head belegt nicht, dass die Dateiauswahl allein auf main grün ist.
- **Übergabe Obsidian:** `renderStatusBlock()` hängt hier je gebauter PR eine Zeile `#Nr · Branch · typecheck/lint/tests/build ✓✗ · Dauer · Install-Art` an, je nicht geprüfter PR eine Zeile mit Grund, dazu «Nicht gebaut: …» mit Gründen, die `--only`-Auswahl und bei Zeitlimit den Windows-Hinweis (spawnSync beendet nur den Node-Prozess, npm-Kinder evtl. nicht). Danach die Werte **von Hand** in die PR-Tabelle oben («Schritt 1 abgeschlossen», Spalte «Build») übertragen.
- **Selbsttest:** 24 Testfälle (neu: `parseArgs --only/--build-timeout`, `parseOnly`/`matchesOnly`, `shouldBuild`, `verifySummary`, `formatDuration`, `SPARSE_DIRS`, Markdown und Statusblock mit Zeitlimit und npm-ci-Fall). Bestehender Fall angepasst: Skip-Gründe stehen jetzt einheitlich als «nicht geprüft (<Grund>)». **Nicht ausgeführt.**
- **Nächster Schritt (System, im Projektordner `C:\Users\redur\Developer\Red-Fit`):**
  1. `npm run test:pr-rohliste` (24 Tests, reine Node-Tests, kein git nötig).
  2. `git worktree list` → Erwartung: Hauptordner + `Red-Fit-fuenfzig`, sonst Reste melden.
  3. `node tools/pr-rohliste.mjs --no-build-base --only 18,11,20` (Kandidaten laut Bewertung Teil 3; #13 und #17 erst nach der offenen Dateiprüfung, dann `--only 13` nachziehen). Mit `--build-timeout 8`, falls `npm ci` für #20 die 5 Minuten reisst.
  4. `git worktree list` danach: wieder nur Hauptordner + `Red-Fit-fuenfzig`. Task-Manager auf hängende `node`/`npm` prüfen, falls ein Zeitlimit griff.
  5. Statusblock unten lesen, Build-Spalte der PR-Tabelle oben nachtragen; Rohliste `.red-loop-anhang/pr-rohliste.md` an Teil 3/5 übergeben.
- **Nicht geprüft:** Cone-Checkout auf diesem Git noch nie gelaufen (ob `git checkout --detach <ref>` bei identischem HEAD den Baum füllt, ist nur per Fallback abgesichert); Junction-`node_modules` mit tsc/vite/vitest ungetestet; `spawnSync`-Timeout beendet auf Windows `npm.cmd`-Kindprozesse evtl. nicht; `eslint .` im Cone ohne `sources/` und `docs/` ungetestet (die ESLint-Ignores dort schaden nicht); `.red-loop-anhang/pr-build-messung.json` liegt in diesem Worktree nicht vor, `--no-build`-Läufe zeigen darum keinen fremden Messwert. Red-UI entfällt, nichts Sichtbares gebaut.

## 2026-12-29 — #20 gegen rote Tests auf main (Agent Tester, aus Messung abgeleitet, Lauf offen)

```text
Datum: 2026-12-29
Branch/Commit: red-loop/d0ea7eb0fb (Basis main 0154d7b5, #20 = claude/fuenfzig, Fix-Quelle #18 = feat/red-id-home-web)
Ziel: Klären, ob #20 die roten Tests auf main behebt, nur bündelt oder rot lässt; Freigabe für Teil «Root-PWA Build grün machen».
Dateien: .red-loop-anhang/pr20-rote-tests.md (neu), obsidian/08-STATUS-UND-TESTS.md
Tatsächlich ausgeführte Befehle: keine (Programmierer-Schritt ohne Befehlsausführung). Kein fetch, kein npm run test, kein git diff/show.
```

- **Zahlen (Messung Besitzer 2026-12-29, hier nicht neu gelaufen):** main typecheck grün, lint rot (1), test 256 grün / 6 rot in `photoBackupService.test.ts`, build grün. #20: 2 Dateien (`.gitattributes`, `package.json`), 0 unter `src/`, `test:selftests` 201/201.
- **Rote Tests den Fällen zugeordnet (aus Quelltext):** die sechs `it`-Fälle in Zeilen 38, 63, 79, 103, 142, 160 rufen `collectPhotoBackup()` mit vorhandenem Asset auf und erreichen `photoBackupService.ts:75` (`asset.blob.arrayBuffer()`). Zeile 30 (synchron) und 178 (Asset vorher gelöscht) bleiben grün. Passt zu «6 rot».
- **Ergebnis: von #20 abgedeckt 0, nicht abgedeckt 6 Tests + 1 Lint (`setNotes.ts:10`) + `vendor/`-Exclude.** #20 fasst keine der Dateien `setNotes.ts`, `photoBackupService.ts`, `photoBackupService.test.ts`, `vitest.setup.ts`, `vite.config.ts` an. `test:selftests` bündelt nur Node-Selbsttests unter `tools/` (27 `*.selftest.mjs` im Worktree); ob es zusätzlich `vitest run` einschliesst, ist ungelesen. Auch dann würde #20 die Fälle nur mitlaufen lassen, nicht beheben.
- **Freigabe für Teil «Root-PWA Build grün machen»:** alle acht Punkte dürfen behoben werden, Quelle #18, vier Dateien Wort für Wort (`setNotes.ts`, `vite.config.ts`, `vitest.setup.ts`, `photoBackupService.test.ts`); eigenen `exclude`-Block im Loop-Branch durch die #18-Version ersetzen. Vorher prüfen, ob #18 auch `photoBackupService.ts` ändert (laut Messung nein). Aus #20 nichts übernehmen.
- **Befehle für den bestätigenden Lauf** und **Tester-Fälle** (0/1/300 Fotos, Blob ohne `arrayBuffer` auf iOS 13, kaputtes Base64 und `__proto__`, Steuerzeichen/Emoji/5000 Zeichen in Set-Notizen, `vendor/`-Exclude unter 2 Minuten, `.gitattributes`-Massen-Diff) stehen in `.red-loop-anhang/pr20-rote-tests.md`.
- **Nicht geprüft:** `git show origin/claude/fuenfzig:package.json` (neue Dependency? `vitest` im Skript?); Diff von #18 an den vier Dateien; ob #18 den Lint-Fehler per Umbau oder `eslint-disable` behebt; Ursache des fehlenden `arrayBuffer` (Vermutung: `structuredClone` des happy-dom-Blobs in fake-indexeddb). Red-UI entfällt, nichts Sichtbares gebaut.

### Nachtrag Fehlerbehebung (gleicher Tag) — Messung als ein Befehl, Checkout-Empfehlung gestrichen

- **Befund bestätigt:** Der Eintrag oben ist ein Plan, keine Prüfung. Auch dieser Schritt hatte **keine Befehlsausführung** und keinen Lesezugriff auf `C:\Users\redur\Developer\Red-Fit\.git` oder andere Worktrees (Zugriff ausserhalb des Loop-Worktrees gesperrt; Git-Objekte sind ohnehin komprimiert). `package.json` von #20 und die vier Dateien von #18 bleiben darum **ungelesen**. Es gibt weiterhin keine gemessene Liste.
- **Behoben (Werkzeug):** `tools/pr-abgleich-rote-tests.mjs` führt den Auftrag in einem Befehl aus: `git fetch --all --prune` → Branch von #20 über `gh pr view` (Fallback `--branch`) → `vitest run --reporter=json` im Worktree, rote Fälle **aus der JSON-Ausgabe** (Datei, Testname, erste Fehlerzeile) → `git diff --stat`/`--name-only`/Diff an den Dateien der roten Tests (Test, Quelldatei, `vitest.setup.ts`, `vite.config.ts`) → `git show origin/<branch>:package.json` (neue/geänderte Skripte, ob eines vitest aufruft, neue Dependencies) → je rotem Test «behebt möglich / bündelt nur / lässt rot» mit Summe → für `feat/red-id-home-web` Stat, relevante Dateien, ob `photoBackupService.ts` berührt ist, ob der `setNotes.ts`-Diff ein `eslint-disable` enthält, und die `git show … > datei`-Zeilen für die Übernahme. Warnt, wenn der Worktree unter `src/`/Setup/Config von `origin/main` abweicht (dann gelten die Zahlen für HEAD, nicht für main). Lesend gegenüber Git: kein checkout, merge, worktree, push. Schreibt `.red-loop-anhang/pr20-rote-tests.gemessen.md` + `.json` und `artifacts/vitest-rote-tests.json` (git-ignoriert). Kein neues Skript in `package.json` (#20 ändert diese Datei; Konflikt vermeiden).
- **Selbsttest:** `tools/pr-abgleich-rote-tests.selftest.mjs`, 8 reine Node-Tests (Argumente, Vitest-JSON inkl. nicht ladbarer Datei, Quelldatei-Ableitung, vitest-Skript-Erkennung ohne Fehltreffer bei `test:foo`, Skript-/Dependency-Diff, Klassifikation «bündeln ≠ beheben», `eslint-disable` nur in hinzugefügten Zeilen, Markdown ohne `git checkout`). Wird von `tools/offline-regressions.mjs` mit entdeckt. **Nicht ausgeführt.**
- **Behoben (Doku):** Die Empfehlung `git checkout origin/feat/red-id-home-web -- <Dateien>` im Anhang und die zwei gleichlautenden «Mechanik»-Sätze oben sind auf `git show origin/<branch>:<datei> > <datei>` korrigiert. Die Frage «bündelt `test:selftests` vitest mit?» ist im Anhang als für das Ergebnis unerheblich eingeordnet: Mitlaufen ändert keine Datei, also nie «behebt». Die Ursache des `arrayBuffer`-Fehlers ist am Code belegt (`mediaRepository.ts:21` speichert den happy-dom-Blob direkt; fake-indexeddb klont mit `structuredClone`, die Kopie hat keinen Blob-Prototyp; nur im Test, nicht im Browser), bleibt aber ohne Lauf eine begründete Vermutung. Die Zuordnung T1–T6 ist als Ableitung gekennzeichnet.
- **Nächster Schritt (System, im Projektordner):** `npm ci` falls `node_modules` fehlt → `node --test tools/pr-abgleich-rote-tests.selftest.mjs` → `node tools/pr-abgleich-rote-tests.mjs --check` → `node tools/pr-abgleich-rote-tests.mjs`. Erwartung: 6 rot in `photoBackupService.test.ts`, #20 berührt keine relevante Datei, «0 abgedeckt / 6 nicht abgedeckt». Dann `pr20-rote-tests.gemessen.md` lesen, Abweichungen hier eintragen, erst danach Teil «Root-PWA Build grün machen» mit den `git show`-Zeilen aus dem Bericht.
- **Nicht geprüft:** Skript und Selbsttest nie gelaufen; Vitest-3-JSON-Format aus Kenntnis, nicht gegen die installierte Version geprüft; `gh.exe`-Aufruf auf diesem Windows; Dauer des Vitest-Laufs (Zeitlimit 10 min, `--test-timeout`).

### Nachtrag Fehlerbehebung 2 (gleicher Tag, Agent Tester) — veraltete Messung, Arbeitsbaum, package.json, Pipes

- **Behoben (Fehler):** `tools/pr-abgleich-rote-tests.mjs` löscht `artifacts/vitest-rote-tests.json` vor jedem Lauf (`removeStaleFile`). Vorher las das Skript nach einem Vitest-Abbruch ohne Report (Config-Fehler, Crash, Zeitlimit) die JSON des **vorherigen** Laufs und meldete alte Zahlen als «gemessen». Jetzt: «Nicht gelaufen» plus stderr im Protokoll. Eine halb geschriebene JSON führt ebenfalls zu «Nicht gelaufen», nicht zu einem Stacktrace.
- **Behoben (kleinere Punkte):** (1) Die Zeile «Diff an den Dateien der roten Tests» nutzt `diffFilesFor()` ohne `package.json`; vorher war die Zahl bei #20 nie leer, obwohl `package.json` keinen Test behebt. (2) Die Abweichungsprüfung vergleicht den **Arbeitsbaum** mit der Basis (`git diff --name-only <base>` ohne `HEAD` plus `git ls-files --others --exclude-standard`), nicht mehr nur HEAD; uncommittete oder untracked Dateien unter `src/`, `vitest.setup.ts`, `vite.config.ts`, `package.json` lösen die Warnung aus. (3) Tabelle 3 maskiert `|` in Datei, Titel und Grund über `cell()`, wie Tabelle 1. (4) Bei Zeitlimit auf Windows `taskkill /PID <pid> /T /F` gegen weiterlaufende Vitest-Worker, Ergebnis im Protokoll.
- **Selbsttest:** jetzt 12 Tests; neu: `diffFilesFor` ohne `package.json`, `isTestRelevantPath`, `removeStaleFile` mit Temp-Datei (vorhanden/fehlend/fehlender Ordner), `cell` (Pipe, Zeilenumbruch, `undefined`), Tabelle 3 mit Pipe in Titel und Grund, Zellenzahl beider T1-Zeilen, Diff-Zeile ohne `package.json`, Warnung «Arbeitsbaum weicht ab» ohne «rot auf main». Kein Test abgeschwächt oder entfernt. **Nicht ausgeführt.**
- **Untracked Anhang:** `.red-loop-anhang/pr20-rote-tests.md` liegt untracked im Worktree und wandert nicht mit dem Commit; das Verzeichnis ist nach Konvention für erzeugte Berichte gedacht (`pr-rohliste.md`, `pr-build-messung.json`). Damit der Plan nicht verloren geht, stehen hier die Tester-Fälle, die nur dort standen:
  - Foto-Backup: 0 / 1 / 300 Fotos à 2 MB (Grenze 25 MiB, klare Meldung, iPhone 8 ohne Speicherüberlauf); Blob ohne `arrayBuffer` (iOS 13 WebView) → Fallback oder klare Meldung statt «is not a function»; Import mit kaputtem Base64, falscher Länge, falschem SHA-256, `__proto__` → abgelehnt, kein lokales Foto überschrieben; zweimal schnell «Exportieren» → ein Download; abgebrochener Teilen-Dialog → kein hängender Spinner.
  - Set-Notizen: Steuerzeichen, Tab, Zeilenumbruch, Emoji, kombinierte Umlaute, 5000 Zeichen, nur Leerzeichen → stabil, Kürzung 140, leer → `undefined`; `setNotes.test.ts` behält nach dem #18-Fix dieselben Erwartungen. ~~`eslint-disable` wäre Pflaster.~~ Korrigiert 2026-12-30: Laut gemeinsamem Beschluss ist die begründete Ausnahmezeile die richtige Lösung, weil das Entfernen der Steuerzeichen Absicht ist und das Verhalten so sicher gleich bleibt.
  - Testlauf: `vendor/`-Exclude greift (kein `vendor/`-Pfad, unter 2 min, `npx vitest run vendor` → «No test files found»); Node 20 und 22 gleiche Zahlen.
  - Mess-Skript: kaputte `vite.config.ts` → «Nicht gelaufen», nicht alte Zahlen; `--skip-test` ohne `artifacts/` → kein Crash; `--branch gibt/es/nicht` → Stat leer, «FEHLT», kein Abbruch; `gh.exe` fehlt → Fallback `--branch`; `--test-timeout 0.05` → Task-Manager ohne Vitest-Reste; untracked `src/x.ts` → Warnung «Arbeitsbaum weicht ab»; Testtitel mit `|` → Tabellen ganz.
  - `.gitattributes` aus #20 (`* -text`): Massen-Diff auf CRLF-Checkout erwartet, nur mit frischem Clone; danach lint und build ohne neue Fehler durch Zeilenenden.
- **Nicht geprüft:** keine Befehle ausgeführt (kein `node --test`, kein Lauf des Skripts); `result.pid` von `spawnSync` nach Zeitlimit und `taskkill /T` auf verwaisten Kindern sind Annahmen aus der Node-/Windows-Doku; Lookbehind-Regex im Selbsttest braucht Node ≥ 10 (CI nutzt 22). Red-UI entfällt, nichts Sichtbares gebaut.

## 2026-12-29 — PR-zu-Branch-Zuordnung bestätigt/korrigiert (Werkzeug erweitert, Lauf offen)

```text
Datum: 2026-12-29
Branch/Commit: red-loop/76f975fc16 (Basis main 0154d7b5)
Ziel: Erwartete Zuordnung der acht Besitzer-PRs zu Remote-Branches am Branch-Namen bestätigen oder korrigieren und in die Rohliste aufnehmen.
Dateien: tools/pr-rohliste.mjs, tools/pr-rohliste.selftest.mjs, .red-loop-anhang/pr-zuordnung-erwartet.json (neu, untracked), obsidian/08-STATUS-UND-TESTS.md
Tatsächlich ausgeführte Befehle: keine (Programmierer-Schritt ohne Befehlsausführung). Kein fetch, kein gh, kein git log.
```

**Zuordnung gegen die Messung vom 2026-12-29 (Tabelle «Rohliste (Messung)» oben), noch nicht in diesem Worktree per `gh` bestätigt:**

| PR | erwartet (Besitzerliste) | gemessen (Branch) | Ergebnis |
|---|---|---|---|
| #12 | `agent/redfit-01` | `agent/redfit-01-opengym-training` | bestätigt |
| #13 | `agent/redfit-04` | `agent/redfit-04-ios-android` | bestätigt |
| #14 | `agent/redfit-05` | `agent/redfit-05-windows-quality` | bestätigt |
| #15 | `agent/redfit-03` | `agent/redfit-03-nutrition` | bestätigt |
| #18 | `feat/red-id-home-web` | `feat/red-id-home-web` | bestätigt |
| #11 | `feat/red-morph-bottom-dock` | `agent/redfit-02-red-morph-ui` | **korrigiert** |
| #17 | unbekannt | `integration/red-fit-opengym-iphone-20261110` | ergänzt |
| #20 | unbekannt | `claude/fuenfzig` | ergänzt |

- **#11 ist nicht `feat/red-morph-bottom-dock`.** `feat/red-morph-bottom-dock-20261108` ist ein eigener Branch ohne offene PR; sein Inhalt kam über PR #8 nach `main` (Eintrag «RED Morph / BBT-Bit inspiriertes Bottom Dock» oben). PR #11 hängt am Agenten-Branch `agent/redfit-02-red-morph-ui` (29 Dateien, 19 `vendor/`, 6 `src/`). Wer #11 bewertet, muss diesen Branch lesen, nicht den Dock-Branch vom 08.11.
- **Werkzeug:** `tools/pr-rohliste.mjs` vergleicht jetzt je Lauf die erwartete Zuordnung mit dem echten Head-Branch. Quelle im PR-Modus: `headRefName` aus `gh pr list`. Ohne gh: Fallback über Commit-Titel (`git log origin/<branch> --format=%s -5` für `agent/*`, `feat/*`, `integration/*`, `claude/*`), Treffer nur bei identischem Titel; weil PR-Titel ohne gh nirgends im Repo liegen, braucht der Fallback das Feld `titles` in `pr-zuordnung-erwartet.json`, sonst steht «nicht bestimmbar» mit den Branch-Kandidaten nach Präfix. Reine Helfer `compareMapping()`, `guessBranchByTitle()`, `branchMatchesExpected()`, `summarizeMapping()`; Präfix-Vergleich an Wortgrenze (`agent/redfit-01` passt auf `…-01-opengym-training`, nicht auf `…-010`).
- **Erwartete Liste:** `.red-loop-anhang/pr-zuordnung-erwartet.json` (Quelle «Besitzerliste 2026-12-29»). Weil `.red-loop-anhang/` untracked ist, steckt dieselbe Liste als `DEFAULT_EXPECTED_MAPPING` im Skript; die Datei hat Vorrang, wenn sie da ist.
- **Ausgabe:** Rohliste `.md` bekommt den Abschnitt «Zuordnung PR → Branch» (Nr, erwartet, ermittelt, Quelle, Ergebnis), die `.json` das Feld `mapping`, der Statusblock hier eine Zeile mit Summe und den korrigierten/ergänzten PRs. Ältere Läufe ohne Zuordnung rendern unverändert.
- **Selbsttest:** 31 Testfälle (neu 7: `branchMatchesExpected`, `compareMapping` mit den acht Fällen oben und mit «nicht bestimmbar», `guessBranchByTitle` Treffer/mehrdeutig/kein Treffer, Konstanten, `renderMappingSection`, Markdown + Statusblock mit Zuordnung). **Nicht ausgeführt.**
- **Nächster Schritt (System, im Projektordner):** `git fetch --all --prune` → `node --test tools/pr-rohliste.selftest.mjs` → `node tools/pr-rohliste.mjs --no-build --no-build-base --no-status --out .red-loop-anhang/pr-rohliste.md`. Erwartung mit gh: Abschnitt «Zuordnung PR → Branch» zeigt «5 bestätigt, 1 korrigiert (#11), 2 ergänzt, 0 nicht bestimmbar». Ohne gh: 8 × «nicht bestimmbar» mit Kandidaten; dann PR-Titel in `titles` eintragen und erneut laufen lassen. Erst dieser Lauf macht aus «gemessen vom Besitzer» ein «hier bestätigt». Abweichung von der Tabelle oben hier vermerken.
- **Nicht geprüft:** ob gh auf diesem Windows installiert und angemeldet ist; ob die acht PRs noch offen sind und ihre Head-Branches seit der Messung gewechselt haben; Selbsttest nicht gelaufen. Red-UI entfällt, nichts Sichtbares gebaut.

## 2026-12-29 — #20 .gitattributes auf Massen-Diff (Agent Tester, Werkzeug gebaut, Lauf offen)

```text
Datum: 2026-12-29
Branch/Commit: red-loop/41ae2598cc (Basis main 0154d7b5, #20 = origin/claude/fuenfzig)
Ziel: Klären, ob die .gitattributes aus #20 Zeilenenden normalisiert und nach Checkout viele Dateien als geändert zeigt; dazu test:selftests im Sparse-Worktree; Ergebnis entscheidet «übernehmen» oder «umbauen» für #20.
Dateien: tools/pr-gitattributes-massendiff.mjs (neu), tools/pr-gitattributes-massendiff.selftest.mjs (neu), obsidian/08-STATUS-UND-TESTS.md
Tatsächlich ausgeführte Befehle: keine (Programmierer-Schritt ohne Befehlsausführung). Kein fetch, kein git show, kein worktree, kein npm run.
```

**Ergebnis: noch keine Zahl.** Die Auftragsfrage («wie viele Dateien gelten allein durch Zeilenenden als geändert, ist `test:selftests` grün?») braucht Befehle, die in diesem Schritt nicht ausführbar waren. Was ohne Lauf feststeht und was die Messung liefern wird:

- **Aus der früheren Messung (oben, Zeile «#20 `.gitattributes`»):** Inhalt `* -text`. Das ist **keine** Normalisierung (kein `text=auto`, kein `eol=lf`); `-text` heisst «Git wandelt nie um». Erwartung frischer Checkout: 0 geänderte Dateien. Gefahr nur im **bestehenden** Windows-Ordner, wenn `core.autocrlf=true` die Dateien als CRLF abgelegt hat: dann zeigt Git nach Übernahme der Datei jede CRLF-Datei als geändert (im Test-Repo bis 8908, für Red-Fit nicht gemessen). Beide Zahlen werden getrennt erfasst.
- **`test:selftests` existiert auf main nicht** (`package.json` Zeilen 7–42). Es kommt erst mit #20; laut Messung des Besitzers dort 201/201 grün. Ob es `vitest run` mit aufruft, ist ungelesen; das Skript erkennt es aus dem Befehl.
- **Werkzeug:** `tools/pr-gitattributes-massendiff.mjs` führt den Auftrag in einem Befehl aus, Mechanik wie `pr-rohliste.mjs` (Sparse-Cone `src public tools` + Root-Dateien, nie `vendor/`): `git worktree list` (fremde Worktrees wie `Red-Fit-fuenfzig` nur protokolliert, eigene Reste unter `artifacts/pr-worktrees/` entfernt) → `git fetch origin --prune` → `git show origin/claude/fuenfzig:.gitattributes` (fehlende Datei = «nicht vorhanden», kein Abbruch) mit Regel-Klassifikation (normalisiert / abgeschaltet / keine Regel) → `package.json` gegen `origin/main` (neue Skripte, Befehl hinter `test:selftests`, neue Dependencies) → **bestehender Ordner:** `core.autocrlf` und `git ls-files --eol` gezählt nach «Index lf, Arbeitsbaum crlf», gesamt und ohne `vendor/`, nach Ordner → **frischer Sparse-Worktree:** `git status --porcelain`, `git diff --stat`, `git ls-files --eol` → `npm run test:selftests` (node_modules als Junction, wenn keine Dependency geändert ist, sonst `npm ci`; Zeitlimit `--test-timeout`, Standard 10 min, bei Zeitlimit `taskkill /T`) mit pass/fail aus der Ausgabe (node --test TAP/spec und vitest) → `git worktree remove --force`, `git worktree prune`, `git worktree list`. Nie merge, push oder checkout im Projektordner. Schreibt `.red-loop-anhang/pr20-gitattributes.gemessen.md` + `.json`. Kein neues Skript in `package.json` (#20 ändert diese Datei).
- **Entscheidungsregel im Skript (`decide()`):** `-text` **und** 0 geänderte Dateien im frischen Checkout **und** `test:selftests` grün = **übernehmen** (mit Hinweis «nach Übernahme einmal frisch auschecken, weil der bestehende CRLF-Ordner sonst N Dateien als geändert zeigt»). Normalisierende Regel, Dateien im frischen Checkout, rote Selbsttests oder fehlendes Skript = **umbauen**. Worktree- oder Zeitlimit-Fehler = **offen**, nie «umbauen» aus einem Werkzeugfehler.
- **Selbsttest:** `tools/pr-gitattributes-massendiff.selftest.mjs`, 9 reine Node-Tests (Argumente; `* -text` vs `text=auto`/`eol=lf`/`binary`/Kommentar/fehlende Datei; `ls-files --eol`-Zählung mit `vendor/`-Trennung und `mixed`; `status --porcelain` und `diff --stat`-Summe inkl. 8908-Fall; Skript-/Dependency-Diff und vitest-Erkennung ohne Endlosschleife; Testzusammenfassung aus TAP, spec, vitest, gemischt, exit ohne Summary; Entscheidungsregel alle Zweige; Markdown inkl. fehlender Datei, Pipe-Maskierung, kein `git checkout`-Rat). Wird von `tools/offline-regressions.mjs` mit entdeckt. **Nicht ausgeführt.**
- **Nächster Schritt (System, im Projektordner `C:\Users\redur\Developer\Red-Fit`):**
  1. `node --test tools/pr-gitattributes-massendiff.selftest.mjs`
  2. `node tools/pr-gitattributes-massendiff.mjs --check` (Git-Version, Worktree-Liste)
  3. `node tools/pr-gitattributes-massendiff.mjs` (Standard: Branch `claude/fuenfzig`, Basis `origin/main`, 10 min Zeitlimit)
  4. `.red-loop-anhang/pr20-gitattributes.gemessen.md` lesen und **hier eintragen:** Regelinhalt, Dateianzahl frisch, Dateianzahl bestehender Ordner (gesamt / ohne `vendor/`), `test:selftests` grün/rot mit Zahl und Dauer, Entscheidung. Danach die zwei «#20 `.gitattributes`»-Zeilen in den Tabellen oben von «offen bis Lauf» auf das Urteil setzen.
  Erwartung: `* -text`, frisch 0, bestehender Ordner je nach `core.autocrlf` 0 oder mehrere tausend (meist `vendor/`), `test:selftests` 201/201 grün → **übernehmen**.
- **Tester-Fälle für den Lauf:** `.gitattributes` im Branch gelöscht → «nicht vorhanden», Urteil umbauen, kein Abbruch · `core.autocrlf=true` im Hauptordner → Zahl «bestehender Ordner» gross, «frisch» null, beide getrennt im Bericht · Regel `text=auto eol=lf` statt `-text` → `git status` im frischen Checkout kann sofort Dateien zeigen, dann zählt diese Zahl · `test:selftests` ruft `vitest run` mit auf → ohne `vendor/` im Cone kein Hänger, aber die 6 roten `photoBackupService`-Tests von main wären auch hier rot; Bericht sagt «rot», Ursache steht im Eintrag «#20 gegen rote Tests auf main» · `node_modules` im Hauptordner fehlt → Junction geht nicht, `npm ci` läuft im Zeitlimit mit · Git ohne `sparse-checkout set --cone` → `read-tree -mu HEAD` als Fallback, Hinweis im Bericht · Pfad mit Leerzeichen → `spawnSync` ohne Shell für git, mit Shell nur für `npm.cmd` · Zeitlimit reisst → Prozessbaum wird **lebend** beendet (`taskkill /T /F` auf die laufende Shell-PID, siehe Nachtrag 2 unten), Worktree wird trotzdem im `finally` entfernt, Urteil «offen» · Branch nach `fetch` verschwunden → Bericht «Branch nicht vorhanden», Exit 1.
- **Nicht geprüft:** keine Befehle ausgeführt (Skript und Selbsttest nie gelaufen); `git ls-files --eol`-Spaltenformat aus der Git-Doku, nicht gegen die installierte Version geprüft; ob `npm.cmd` über `shell: true` die Exit-Codes sauber durchreicht; Junction-`node_modules` mit `node --test` auf Windows ungetestet; ob #20 inzwischen weitere Commits hat. Red-UI entfällt, nichts Sichtbares gebaut.

### Nachtrag Fehlerbehebung (gleicher Tag) — Urteil gesetzt, Cone deckte die Selbsttests nicht

- **Befund bestätigt:** Der Eintrag oben lieferte Werkzeug und Anleitung, aber keine Zahl und kein Urteil. Auch dieser Schritt hatte **keine Befehlsausführung**: kein `git show`, kein Worktree, kein `npm run test:selftests`. Die eigene Messung fehlt weiterhin.
- **Urteil trotzdem gesetzt, mit Herkunft:** Die drei Fakten der Entscheidungsregel liegen aus der Messung des Besitzers vom 2026-12-29 vor (Abschnitt «Rohliste (Messung)», Zeile «#20 `.gitattributes`»): Inhalt `* -text` (keine Normalisierung, Umwandlung abgeschaltet), **frisch ausgecheckt 0 geänderte Dateien**, `test:selftests` **201/201 grün**. Nach der gemeinsam beschlossenen Regel ergibt das **übernehmen**. Beide Tabellenzeilen «#20 `.gitattributes`» stehen jetzt auf **«übernehmen (vorläufig)»** statt «offen bis Lauf». Vorläufig heisst: Der eigene Lauf von `tools/pr-gitattributes-massendiff.mjs` steht aus; zeigt er Dateien allein durch Zeilenenden im frischen Checkout oder rote Selbsttests, wird daraus «umbauen». Für den bestehenden Windows-Ordner gilt weiter: bei `core.autocrlf=true` nach Übernahme bis zu 8908 Dateien als geändert (Test-Repo), Abhilfe frischer Checkout.
- **Werkzeugfehler gefunden und behoben (ohne Lauf, aus den Dateien belegbar):** Der Sparse-Cone `src public tools` hätte `test:selftests` **rot aus Werkzeuggrund** gemacht: `tools/cloudflare-deploy.selftest.mjs` liest `docs/CLOUDFLARE-DEPLOY.md`, `tools/native-shell.selftest.mjs` liest `src-tauri/tauri.conf.json`, `tools/opengym-progression.selftest.mjs` importiert 70 Dateien aus `vendor/opengym-upstream/frontend/src/lib`. Neuer Cone: `src public tools docs src-tauri vendor/opengym-upstream/frontend/src/lib` (Cone-Modus nimmt nur diesen Teilbaum plus die direkten Dateien seiner Elternordner, nicht die übrigen 8.8k `vendor/`-Dateien). Das Skript prüft zusätzlich zur Laufzeit: Es liest alle `tools/*.selftest.mjs` des Branches per `git show`, sammelt die gelesenen Pfade ausserhalb `tools/` (`resolve(root, …)`, `new URL("../…")`, `from "../…"`) und meldet fehlende Pfade im Worktree. Sind Selbsttests rot **und** fehlen solche Pfade, lautet das Urteil «offen (Werkzeuggrund)», nicht «umbauen».
- **Weitere Tester-Fälle aus dem Befund eingebaut:**
  - `core.autocrlf` wird mit `git config --show-origin` erfasst, im bestehenden Ordner und im Worktree, und steht im Bericht.
  - `.gitattributes` im Worktree: vorhanden **und** byteweise gleich dem `git show`-Inhalt (CRLF/LF neutral). Fehlt sie oder weicht sie ab, ist die Messung ungültig → «offen», nie «übernehmen».
  - `git status` wird je Pfad gegen `git ls-files --eol` getrennt in «allein durch Zeilenenden» (i/lf w/crlf oder umgekehrt) und «andere Ursache»; nur die erste Zahl entscheidet, die zweite macht «offen» mit Hinweis auf `git diff --stat`.
  - `vendor/`-Dateien ausserhalb des erlaubten Teilbaums werden gezählt (`git ls-files -t -- vendor`, nur `H`-Einträge, siehe Nachtrag 2: ohne `-t` zählte das alle 8.8k Sparse-Einträge mit); mehr als 0 → «offen» (Sparse-Checkout hat nicht gegriffen).
  - Junction: `isLinkTo()` erkennt den Link über `lstat`, `readlink` **oder** `realpath` gegen das echte `node_modules`; entfernt wird nur ein Link, nie ein echtes Verzeichnis. Bleibt der Link hängen, wird `git worktree remove --force` **nicht** ausgeführt (sonst könnte es durch die Junction ins echte `node_modules` löschen), der Worktree bleibt mit Anleitung stehen. Dasselbe gilt für eigene Reste beim Start. `--check` macht jetzt eine Junction-Selbstprüfung (anlegen, erkennen, entfernen, Marker im echten Ordner unversehrt) und endet mit Exit 1, wenn sie scheitert; dann nur mit `--keep` laufen.
- **Selbsttest:** 12 Testfälle (neu: `splitEolChanges`, `vendorOutsideCone`, `selftestExternalPaths`/`missingInCone` inklusive Prüfung, dass jeder gelesene Pfad im Cone liegt, und die vier neuen `decide()`-Zweige). **Nicht ausgeführt.**
- **Dateien:** `tools/pr-gitattributes-massendiff.mjs`, `tools/pr-gitattributes-massendiff.selftest.mjs`, `obsidian/08-STATUS-UND-TESTS.md`.
- **Nächster Schritt (System, im Projektordner):** unverändert die vier Befehle oben; bei Schritt 2 (`--check`) muss `junction.ok: true` stehen. Danach das Urteil hier bestätigen oder auf «umbauen» setzen.

### Nachtrag 2 Fehlerbehebung (2026-12-29) — Werkzeug konnte «übernehmen» nie erreichen

- **Befund bestätigt, vier Fehler im Werkzeug (nie gelaufen, aus Code und Git-Doku belegbar):**
  1. **`git ls-files -- vendor` ignoriert Sparse-Checkout.** Es listet alle Index-Einträge, also alle ~8.8k `vendor/`-Dateien, auch die mit Skip-Worktree-Bit, die gar nicht auf der Platte liegen. `vendorOutsideCone()` meldete darum immer «ausserhalb > 0» und `decide()` immer **«offen»**. Der angekündigte Bestätigungslauf hätte das Urteil nie bestätigen können. **Behoben:** `git ls-files -t -- vendor`; nur `H`-Einträge (auf Platte) zählen, `S`-Einträge (Sparse) werden getrennt ausgewiesen. Zeilen ohne Tag gelten als vorhanden, damit ein falscher Aufruf nie ein Leck versteckt. Die Stichprobe der Treffer wird zusätzlich per `existsSync` bestätigt und steht im Bericht.
  2. **Regex für `git ls-files --eol` brach bei Attributen mit Leerzeichen.** Laut git-ls-files(1) ist die Attributspalte z. B. `attr/text eol=lf`. Mit dem Whitespace-Regex landete `eol=lf<TAB>pfad` im Pfad: `splitEolChanges()` fand keinen Status-Pfad wieder → `eol=0`, `other=N` → Urteil «offen» statt **«umbauen»**. Genau der Auftragsfall (`text=auto`/`eol=lf`) wäre falsch bewertet worden; `byTopDir` bekam den Schlüssel «eol=lf». **Behoben:** neuer Parser `parseEolLine()` splittet am **letzten Tab**, die Attributspalte darf Leerzeichen enthalten. Pfade mit Leerzeichen bleiben erhalten (Status und `--eol` zitieren gleich).
  3. **`taskkill /PID` nach `spawnSync`-Zeitlimit war wirkungslos.** `spawnSync` hat die Shell (`cmd.exe`) beim Zeitlimit schon beendet; `node`/`vitest` hingen weiter, `/T` auf eine tote PID schlägt fehl. Die frühere Zusage «Zeitlimit reisst → taskkill /T» stimmte nicht. **Behoben:** `npm ci` und `npm run` laufen über `runTree()` (asynchron, `spawn`); der Timer feuert, **solange der Baum lebt**, und ruft `taskkill /PID <shell> /T /F` (Windows) bzw. `kill` auf die Prozessgruppe (POSIX, `detached`). Ob das klappte, steht als Hinweis im Bericht («Prozessbaum beendet» oder «FEHLGESCHLAGEN — Task-Manager prüfen»). Nach 10 s Gnadenfrist wird nicht weiter auf hängende Pipes gewartet. `main()` ist dafür `async`.
  4. **`w/(\S+)` übersprang Skip-Worktree-Dateien** (`w/` ist dort leer), «Dateien gesamt» war untererfasst. **Behoben:** `w/` darf leer sein; `countEol()` zählt sie in `total` und weist sie als `skipWorktree` aus; Bericht zeigt beide Zahlen.
- **Selbsttest:** jetzt 14 Testfälle (neu: `parseEolLine` mit `text eol=lf`, leerem `w/`, Pfad mit Leerzeichen, CR am Zeilenende; `treeKillCommand` für win32 und POSIX). Erweitert: `countEol` mit Sparse-Zeile und `text eol=lf`-Zeile (kein Ordner «eol=lf»); `splitEolChanges` mit dem Auftragsfall `* text=auto eol=lf` + drei Status-Pfaden inklusive Leerzeichen → `eol=3, other=0`, Urteil «umbauen»; `vendorOutsideCone` mit `-t`-Ausgabe (2 H + 2 S ausserhalb → outside 0; 2 H ausserhalb → outside 2; ohne Tag → zählt); Bericht zeigt «8908, davon Sparse 8838, auf Platte 70». **Nicht ausgeführt.**
- **Tester-Fälle für den Lauf (aus dem Befund):**
  - Lauf gegen `claude/fuenfzig`: im Bericht muss «vendor/-Dateien auf Platte ausserhalb des erlaubten Teilbaums» **0** stehen und «Sparse (S)» im Bereich 8.8k.
  - Testbranch mit `* text=auto eol=lf` und einer CRLF-Datei: Urteil **«umbauen»**, «davon allein durch Zeilenenden» > 0, «andere Ursache» 0.
  - `--test-timeout 0.01` (0,6 s): Urteil «offen», Bericht-Hinweis «Prozessbaum beendet», im Task-Manager keine `node`/`vitest`-Reste.
  - Pfad mit Leerzeichen in `src/` im frischen Checkout als geändert: zählt unter «Zeilenenden», nicht unter «andere Ursache».
- **Urteil für #20:** unverändert **übernehmen (vorläufig)**, weiterhin nur aus der Messung des Besitzers; der eigene Lauf (vier Befehle oben) steht aus und ist erst jetzt überhaupt in der Lage, «übernehmen» zu liefern.
- **Nicht geprüft:** keine Befehle ausgeführt; `git ls-files -t`-Tags und `--eol`-Spaltenformat aus der Git-Doku; ob `taskkill /T` auf die `cmd.exe`-PID bei `shell: true` wirklich `npm.cmd → node → vitest` mitnimmt, ist aus der Windows-Doku angenommen, nicht gemessen.
- **Dateien:** `tools/pr-gitattributes-massendiff.mjs`, `tools/pr-gitattributes-massendiff.selftest.mjs`, `obsidian/08-STATUS-UND-TESTS.md`.

## 2026-12-29 — #11 src/-Dateien gegen gemergtes #10 (Messwerkzeug gebaut, Lauf offen; Vorhersage unten ist KEIN Messwert)

```text
Datum: 2026-12-29 (Nachtrag nach Befund «FEHLER»: Kernaufgabe nicht ausgeführt)
Branch/Commit: red-loop/2d11ff5140 (Basis main nach Merge PR #10, HEAD c8808801)
Ziel: Die 6 src/-Dateien aus PR #11 (agent/redfit-02-red-morph-ui) je einzeln einordnen: schon in main, abweichend aber überholt, oder noch nützlich; Ergebnis in Spalte «umbauen: was davon».
Dateien: tools/pr11-src-abgleich.mjs (neu), tools/pr11-src-abgleich.selftest.mjs (neu), package.json (2 Skripte), obsidian/08-STATUS-UND-TESTS.md. Nichts gemergt, kein src/-Code geändert.
Tatsächlich ausgeführte Befehle: keine. Dieser Schritt läuft ohne Befehlsausführung; Lesezugriff ausserhalb des Worktrees (Hauptrepo .git, andere Ordner) ist gesperrt. Der Branch liegt nur in Git-Objekten und war nicht lesbar.
```

**Stand nach dem Befund (ehrlich):** Der Auftrag ist eine Messung (`git diff` über die sechs Dateien). Sie ist in diesem Schritt **nicht ausführbar** und wurde **nicht ausgeführt**. Was unten steht, ist eine statische Vorhersage aus dem main-Stand; sie darf **nicht** in die Spalte «umbauen: was davon» übernommen werden, solange der Lauf fehlt. Damit die Messung beim nächsten Lauf nicht wieder an Zeit oder Hand scheitert, gibt es jetzt ein Werkzeug, das genau den geforderten Vergleich ausführt und das Ergebnis fertig für die Spalte schreibt:

```
npm run test:pr11-abgleich      # Selbsttest der reinen Helfer (node --test, kein git)
npm run pr:11-abgleich          # fetch → gh pr view 11 → name-status → je Datei show/diff → Urteil
node tools/pr11-src-abgleich.mjs --check     # nur: git, gh, Refs vorhanden?
```

Der Lauf schreibt `.red-loop-anhang/pr11-src-abgleich.gemessen.md` (+ `.json`) und hängt hier einen Block «#11 src/-Dateien gegen origin/main gemessen» an, dessen Zeile «Spalte «umbauen: was davon»» wörtlich in die PR-Tabelle gehört. So beantwortet das Werkzeug die vier Punkte des Befunds:

1. **Kernaufgabe:** `git diff --name-status -M origin/main...origin/<branch> -- src/`, dann je Datei `git show` beider Seiten, `git diff --quiet base ref -- <Datei>` («schon in main» = identisch) und `git diff -U0 base...ref -- <Datei>`. Nur lesend, kein checkout, kein merge.
2. **Urteil für alle Dateien, auch die drei Tests:** neue Testdateien werden auf ihre Markup-Marker (Klassen, Attribute, aria-Werte aus `querySelector`/`getAttribute`/`toHaveClass` …) geprüft und gegen die Komponente **auf main** gesucht. Alles gefunden → «noch nützlich»; etwas fehlt → «noch nützlich, anpassen» mit Liste der fehlenden Marker. Ein erweiterter Test (BottomNav) wird hunkweise geprüft: neue `it`-Blöcke gezählt, deren Marker gegen `BottomNav.tsx` auf main.
3. **Sechste Datei:** kommt aus der gemessenen Dateiliste, nicht aus der Formulierung. Die fünf im Auftrag genannten Dateien sind im Werkzeug fest hinterlegt; jede weitere `src/`-Datei im Diff wird als «die sechste Datei aus der Rohliste» ausgewiesen, fehlende genannte Dateien ebenfalls.
4. **Zusatzänderungen in CSS und Modal.tsx:** jeder Hunk wird getaggt: Selektor-Fix (wörtliches `\n` in zwei Zeilen getrennt), nur `as const`, schon in main, andere. Nur bei «0 andere» gibt es «noch nützlich» bzw. «überholt»; sonst «abweichend, Zusatz einzeln bewerten» mit den Hunk-Köpfen. Zusätzlich wird gemeldet, ob die Branch-Datei `GlassSurface` nicht kennt (Stand vor #10) und ob der Merge-Commit von #10 im Branch enthalten ist.

**Sechste Datei (Vorhersage, nicht gemessen):** vermutlich `src/components/feedback/Modal.test.tsx`, abgeleitet aus «neue Tests für Modal und Button» in der Zeile «#11 gegen #10» oben. Im Worktree existiert weder `Modal.test.tsx` noch `Button.test.tsx`. Der Lauf ersetzt diese Vermutung durch die Dateiliste.

**Herkunft der Vorhersage unten:** Vergleich der Worktree-Dateien (Stand main nach #10) mit dem, was Rohliste und Messung über #11 sagen. Der echte Diff ist **nicht gelesen**. Was #11 in den sechs Dateien zusätzlich ändert, ist unbekannt.

| Datei | Stand main nach #10 (gelesen) | Urteil (Vorhersage, ungemessen) | Was davon, wie (Vorhersage) |
|---|---|---|---|
| `src/styles/components.css` | Zeile 20 `.btn:active,\n.btn[data-pressed="true"]`, Zeile 76 `.icon-btn:active,\n.icon-btn[data-pressed="true"]`. `\n` steht wörtlich im Selektor. Zeilen 663 bis 671 (reduced motion) sind korrekt. | **noch nützlich** | Nur die zwei Selektor-Zeilen: `\n` durch Zeilenumbruch ersetzen. Ursache: ein Tool hat `\n` als Text statt als Umbruch geschrieben; gleiche Ursache in `mobile.css`. Alles Weitere aus #11 an dieser Datei: unbekannt, erst im Diff lesen; Farben/Abstände wären gegen den GlassSurface-Stand nach #10 «überholt». |
| `src/styles/mobile.css` | Zeile 104 `.bottom-nav__item:active,\n.bottom-nav__item[data-pressed="true"]`, gleicher Fehler. | **noch nützlich, nur diese Zeile** | Nur Zeile 104. Alle anderen Dock-Regeln in `mobile.css` sind bis Schritt 5 gesperrt (Eigener Entscheid, Tabelle oben); der Gedrückt-Zustand ist die ausdrücklich erlaubte Ausnahme. |
| `src/components/feedback/Modal.tsx` | Zeile 145 `role: "dialog"` ohne `as const` im `props`-Objekt des `BottomSheet`. `Modal.tsx` hat seit #10 `GlassSurface` und die `material`-Prop. typecheck auf main laut Messung grün. | **abweichend, aber überholt** | Die Änderung ist eine Typ-Härtung ohne messbaren Effekt (typecheck grün, `role` als `string` wird von `div` und `GlassSurface` angenommen). Mitnehmen ist erlaubt, aber nur als Ein-Wort-Patch an Zeile 145. Die Datei aus #11 ganz übernehmen wäre falsch: #11 kennt `GlassSurface`/`material` vermutlich nicht (Branch älter als #10, nicht belegt). |
| `src/components/feedback/Modal.test.tsx` (neu) | fehlt auf main. | **offen, Inhalt ungelesen; nützlich, falls er zum heutigen Markup passt** | Vor Übernahme gegen `Modal.tsx` lesen: Props `open`/`title`/`onClose`, `role="dialog"`, `aria-modal`, Schliessen-Knopf mit `aria-label="Schliessen"` und `data-dialog-close`, Klassen `modal`, `modal__header`, `modal__title`, `modal__close`, `overlay`; `BottomSheet` mit `material="glass"` rendert `GlassSurface`. Fokus-Falle und `inert` laufen nur mit DOM-Effekten, nicht mit `renderToStaticMarkup`. Passt alles: übernehmen. Erwartet er anderes Markup: anpassen, nicht die Komponente. |
| `src/components/ui/Button.test.tsx` (neu) | fehlt auf main. `Button.tsx` nutzt `usePress` (`data-pressed` bei Pointer/Space/Enter), Klassen `btn`, `btn--<variant>`, `btn--small`, `btn--auto`; `IconButton` mit `aria-label` und `icon-btn`. | **offen, Inhalt ungelesen; nützlich, falls er zum heutigen Markup passt** | Gleiche Prüfung wie bei `Modal.test.tsx`. Ein Test auf `data-pressed` ist nur mit echten Events (happy-dom) sinnvoll, nicht statisch. Prüfen, ob `vitest.setup.ts` nach dem #18-Fix die nötige Umgebung liefert. |
| `src/components/layout/BottomNav.test.tsx` (erweitert) | 3 Fälle auf main: fünf Links mit Labels, `aria-current` inkl. `/progress` → `/body`, `data-dock-state="expanded"`. Rendert mit `renderToStaticMarkup`. | **teils überholt, teils nützlich** | Nützlich: Fälle zum Gedrückt-Zustand (`data-pressed` am `bottom-nav__item`, Tastatur Space/Enter). Überholt: jeder Fall, der ein anderes Dock-Markup annimmt als `nav[aria-label='Hauptnavigation']` mit `bottom-nav__inner`, `bottom-nav__selection`, `data-dock-state`, `data-active-index` (Stand #8/#10, `BottomNav.tsx` ist nicht unter den 6 Dateien, #11 ändert das Dock also nicht). Nur die zusätzlichen `it`-Blöcke einzeln übertragen, die drei bestehenden Fälle behalten. |

**Zusammenfassung der Vorhersage (kein Messwert):** 2 Dateien vermutlich noch nützlich (je 1 bis 2 Zeilen), 1 vermutlich überholt, 3 Testdateien ohne Urteil, weil ungelesen. Die Spalte «umbauen: was davon» in der PR-Tabelle trägt deshalb den Vermerk «ungemessen» und wird erst durch den Lauf gefüllt.

**Erwartung an den Lauf, damit man Abweichungen erkennt:** die Dateiliste hat 6 Einträge, davon 5 genannt und 1 sechste; `components.css` und `mobile.css` zeigen nur Selektor-Fix-Hunks (sonst «einzeln bewerten»); `Modal.tsx` nur den `as const`-Hunk; die drei Tests bekommen über die Marker ein Urteil. Zeigt der Lauf etwas anderes, gilt der Lauf.

**Werkzeug, Grenzen:** Marker-Prüfung ist Textsuche in der Komponente auf main, keine DOM-Prüfung; dynamisch gebaute Klassen (`btn--${variant}`) werden als «nur als Präfix gefunden» gemeldet, nicht als fehlend; `aria-current`, `page` und `href` gelten als Framework-Marker (react-router) und zählen als gefunden. Kein Vitest-Lauf, keine Bilder. Selbsttest deckt alle reinen Helfer ab (Parser für name-status und Unified Diff, Hunk-Tags, Marker, Urteil je Fall, Spaltentext, Report-Wortlaut), ist in diesem Schritt aber **nicht gelaufen** (statisch geprüft, nicht ausgeführt).

**Nicht geprüft:** echter Branch-Diff und Inhalt der drei Testdateien; ob die Tests aus #11 auf dem heutigen main grün laufen; ob `\n` im Browser wirklich wie beschrieben wirkt; Merge-Base von #11 (vor oder nach #10, der Lauf misst es); Selbsttest und Werkzeug nicht ausgeführt. Red-UI entfällt, nichts Sichtbares gebaut.

## 2026-12-30 — Design Schritt 2: Build-Lauf und Nav-Sichtprüfung (geprüft, nicht gelaufen)

```text
Datum: 2026-12-30
Branch/Commit: red-loop/aafa96b3f7, HEAD e9b21522 (Basis dieses Eintrags; früher hier falsch als 5b72fb2f angegeben)
Ziel: typecheck, lint, build wirklich laufen lassen; RED-UI-Sichtprüfung der Bottom Nav (hell/dunkel, normal/kompakt, 320/390 px).
Dateien: tools/nav-pruefung.mjs (Prüfskript, versioniert), dieser Eintrag. Keine Änderung an src/.
Tatsächlich ausgeführte Befehle: keine. Auch die Fehlerbehebung (2. Runde) hatte keine Befehlsausführung.
Nachtrag 2026-12-30: korrigiert auf red-loop/ad0d893022, HEAD 39999a6d.
```

**Korrektur Skriptpfad (Nachtrag 2026-12-30):** Das Prüfskript liegt in `tools/nav-pruefung.mjs`, nicht in `.red-loop-anhang/`. In `.red-loop-anhang/` liegt nur der Fahrer aus dem Skill (`.red-loop-anhang/skills/red-ui/scripts/fahren.mjs`). `tools/nav-pruefung.mjs` ist ein `--vorher`-Modul und läuft nur über diesen Fahrer, nicht allein mit `node`.

**Warum nicht gelaufen:** Weder der Programmierer- noch der Fehlerbehebungs-Schritt konnte Befehle ausführen. Das ist eine Grenze der Werkzeuge, kein Versäumnis beim Versuch, aber das Ergebnis bleibt gleich: Es gibt keine Messwerte. Den Lauf muss jemand mit Shell machen (Besitzer oder ein Schritt mit Befehlsausführung). Die genaue Reihenfolge steht unten unter «Lauf-Anleitung».

**Status Schritt 2: geprüft, nicht gelaufen.** Keine Meldung «Tokens stehen, Build grün» an ChatGPT. Grund: Kein Befehl ist gelaufen. Die Meldung kommt erst, wenn `npm run typecheck`, `npm run lint` und `npm run build` **alle drei mit Exit 0** gelaufen sind und die Zahlen unten eingetragen sind.

### Befehle

Stand Nachtrag 2026-12-30: Im Worktree liegen keine Ergebnisse vom Systemlauf (`.red-loop-anhang/` enthält nur die Skills). Darum bleibt jede Zelle «geprüft, nicht gelaufen». Werte nur mit Quelle eintragen.

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand | Quelle |
|---|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen | – |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartet nach Schritt 3: grün, 0 Fehler (siehe unten) | – |
| `npm run build` | – | – | – | Initial-JS, CSS, Three-Chunk: nicht gemessen | geprüft, nicht gelaufen | – |

Letzter echter Messwert (Besitzer, main `0154d7b5`, nicht dieser Worktree): typecheck grün, build grün, lint rot mit 1 Fehler.

**Lint-Altbestand `setNotes.ts` (statisch belegt):** `src/services/workout/setNotes.ts:10` enthält `.replace(/[\u0000-\u001f\u007f]/g, " ")`, das ist `no-control-regex`. Die Datei stammt aus dem Eintrag «2026-11-08 — openGym-Satznotizen» (oben) und gehört nicht zu den Design-Dateien (`tokens.css`, `utilities.css`, `mobile.css`, `components.css`, Seiten-CSS). Der Git-Beleg (`git log --oneline main..HEAD -- src/services/workout/setNotes.ts` soll leer sein) ist **nicht gelaufen**. Lösung liegt in PR #18 (Wort für Wort übernehmen, Herkunft #18), als eigener kleiner Schritt, nicht in Schritt 2.

**Nachtrag 2026-12-30, Lint-Ursache und Behebung:** Ursache war `src/services/workout/setNotes.ts:10`, Regel `no-control-regex`. Sie kommt **nicht** vom Design. Behoben in Schritt 3 (Commit `dec92b3d`, Eintrag «Schritt 3: Lint-Fehler `setNotes.ts`» unten) mit einer begründeten Ausnahmezeile `// eslint-disable-next-line no-control-regex -- …`. Das Verhalten bleibt gleich. Per Grep geprüft: Die Ausnahmezeile steht jetzt in Zeile 10, der Regex in Zeile 11. Selbst geschrieben, nicht aus #18 (Konflikt beim Merge von #18 möglich). Erwartet: 0 Lint-Fehler. Nicht gelaufen.

### Nav-Sichtprüfung

Bilder: **keine**. RED UI gibt ohne Bilder kein OK. Das Prüfskript steht bereit:

### Lauf-Anleitung (im Worktree, in dieser Reihenfolge)

```
git rev-parse --short HEAD                                         # in den Kopf oben eintragen
npm run typecheck ; echo "exit $LASTEXITCODE"                      # Exit-Code, Zahl der TS-Fehler
npm run lint      ; echo "exit $LASTEXITCODE"                      # Exit-Code, «N problems (E errors, W warnings)»
npm run build     ; echo "exit $LASTEXITCODE"                      # Exit-Code, Vite-Tabelle: index-*.js, index-*.css, Three-Chunk (kB und gzip)
git log --oneline main..HEAD -- src/services/workout/setNotes.ts   # muss leer sein = Altbestand
git diff --stat main..HEAD -- src/                                 # zeigt, welche src-Dateien der Branch berührt
npm run preview                                                    # zweites Fenster, Port merken
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today --aus .red-loop-anhang/nav-bilder --projekt . --vorher tools/nav-pruefung.mjs --fenster 320x568@2,390x844@3
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today --aus .red-loop-anhang/nav-bilder-ruhig --projekt . --vorher tools/nav-pruefung.mjs --fenster 320x568@2,390x844@3 --ruhig
(beide fahren-Zeilen noch einmal mit --url http://localhost:4173/nutrition und eigenem --aus-Ordner)
```

Lint-Altbestand gilt als belegt, wenn (a) die Lint-Ausgabe genau 1 Fehler zeigt, (b) dieser in `src/services/workout/setNotes.ts` steht (`no-control-regex`) und (c) der `git log`-Befehl leer ist. Zeigt Lint mehr Fehler oder einen in einer Design-Datei, ist es kein Altbestand.

*Historisch seit Schritt 3:* Nach Commit `dec92b3d` ist der `git log`-Befehl nicht mehr leer, und Lint soll 0 Fehler zeigen. Jeder Lint-Fehler ist jetzt ein neuer Fehler, kein Altbestand.

Es fährt 6 Varianten (hell/dunkel × normal/kompakt/gedrückt) je Fenster und schreibt `nav-messung.json` mit: Radius Dock und Selektion, Abstand Selektion zur Aussenkante, Label `scrollWidth > clientWidth`, Platz und Textbreite je Label bei Ist-Grösse und bei 12 px, `transform` und `:active` beim Drücken, Dock ausserhalb des Fensters, letzter Inhalt hinter der Nav. Kompakt wird echt durch Scrollen erreicht; ist die Seite zu kurz, fügt es einen 2000-px-Platzhalter **vor dem letzten echten Kind** von `.app-shell__content` ein (`platzhalter: "vor-letztem-inhalt"`). Gibt es kein Kind, kommt er an `body` und `letzterInhaltVerdeckt` ist `null` (nicht verwertbar, nicht «nichts verdeckt»). «Verdeckt», `navOben` und `luftZurNav` stehen unter `unten` und werden erst **nach** dem Scrollen ans Seitenende und 500 ms Übergang gemessen, also im Kompakt-Zustand, den man unten wirklich sieht (`dockStateUnten`, `navHoeheUnten`).

Korrektur am Skript (2026-12-30, Befund Tester): Vorher drückte «gedrückt» auf «Training» und liess auf dem Link los. Das war ein Klick, react-router wechselte auf `/training`, und Bild und Messung zeigten verschiedene Seiten, das gedrückte Item war zugleich das gewählte. Jetzt wird das erste **nicht gewählte** Item gedrückt, vor `mouse.up()` geht der Zeiger auf (1, 1), und je Fenster steht eine Zeile `*-gedrueckt-pfadcheck` mit `startPfad`, `pfadNachLoslassen` und `gleich` in `nav-messung.json`. Ist `gleich: false`, ist die Druck-Messung ungültig. Der Fehler wurde statisch gefunden, ein Lauf hat ihn nicht bestätigt.

**Aus dem CSS abgeleitet (kein Messwert, `src/styles/mobile.css`):**

| Prüfpunkt | Ist im Code | Urteil (Vorhersage) |
|---|---|---|
| Dock Radius | `--radius-xl` = 24 px, normal (`:42`) und kompakt (`:150`). Höhe 76 px bzw. 60 px | Radius 24 stimmt. Eine echte Pille wäre es erst mit Radius = halbe Höhe (38 / 30 px). Bei 24 px ist es ein stark gerundetes Rechteck. |
| Selektion konzentrisch | `--radius-lg` = 18 px (`:71`), Padding 6 px (`mobile.css:38`), Rand 1 px (`:41`) | Genau konzentrisch wären 24 − 6 (Padding, `:38`) − 1 (Rand, `:41`) = **17 px**. Der Token 18 px bleibt **mit Absicht** (Beschluss 2026-12-30). Abweichung 1 px, «klein / angenommen». |
| Druck-Zustand | nur `transform: scale(0.96)` (`:104`), bei `prefers-reduced-motion` auf `none` (`:189`) | Bei «weniger Bewegung» per System gibt es **keinen sichtbaren Druck-Zustand**. «stört». Für Schritt 3: Hintergrund-Wechsel statt Skalieren. Die App-Einstellung `data-reduced-motion="true"` schaltet nur Übergänge ab, das Skalieren bleibt. |
| Labels umbrechen | `white-space: nowrap`, `text-overflow: ellipsis`, `max-height: 16px` | Kein Umbruch möglich. Zu lange Labels werden mit «…» gekürzt, das ist der Fall, der gemessen werden muss. |
| Selektion kompakt | 60 − 2 − 12 = 46 px hoch | Tap-Fläche ≥ 44 px bleibt. |
| Label-Grösse | 10,5 px, unter 360 px 10 px (`:98`, `:170`) | Unter «Schrift ab 13 px» aus der RED-UI-Kontrolle (Skill, keine Projektregel; Regel 9 nennt 16 px nur für Eingabefelder); schon bekannt, Schritt 3. |

**Platz fürs Label (gerechnet, nicht gemessen):**

| Fenster | Dock-Breite | Item-Breite | Platz Label | «Ernährung» heute | «Ernährung» 12 px / 600 (geschätzt) |
|---|---|---|---|---|---|
| 320 px | 320 − 2 × 8 = 304 | (304 − 2 − 12 − 4 × 3) / 5 = 55,6 | ≈ 53,6 px | 10 px, ≈ 51–54 px → schon heute knapp, «…» möglich | ≈ 62–65 px → **passt nicht** |
| 390 px | 390 − 2 × 12 = 366 | (366 − 14 − 12) / 5 = 68 | ≈ 66 px | 10,5 px, ≈ 54–57 px → passt | ≈ 62–65 px → **passt knapp**, 1–4 px Luft |

Grundlage für Schritt 3: 12 px für Nav-Labels nur, wenn bei 320 px Platz geschaffen wird (Gap 3 → 0, Item-Padding 1 → 0, Dock-Rand 8 → 6 px bringt ≈ 3 px pro Item, reicht vermutlich nicht) oder das Label «Essen» heisst. Erst messen, dann entscheiden.

**Was Tester konkret prüfen soll (beim Lauf):**
1. 320 × 568, `/nutrition`, hell und dunkel: hat «Ernährung» heute schon «…»? (`abgeschnitten` in der Messung und Bild 2× vergrössern)
2. Druck mit `--ruhig`: ist auf dem Bild `*-gedrueckt` irgendein Unterschied zu `*-normal`? Erwartet: nein.
3. Kompakt auf einer leeren Seite (frische Datenbank, `/today` ohne Einträge): wird kompakt ohne Platzhalter überhaupt erreicht? Und auf einer vollen Liste (Ernährung mit 30 Einträgen): verdeckt die Nav den letzten Eintrag? (`unten.letzterInhaltVerdeckt`, `unten.luftZurNav`). Steht `platzhalter: "body"`, ist der Wert `null` und nicht verwertbar.
3a. Nach `*-gedrueckt`: `pfadcheck.gleich` muss `true` sein (Pfad = Start-URL). Bei `false` die Druck-Bilder verwerfen.
3b. `/nutrition` mit 30 Einträgen: `unten.dockStateUnten` muss `compact` sein, sonst misst «verdeckt» den falschen Zustand.
4. Systemschrift gross (iOS Dynamic Type / Browser-Zoom 200 %): bricht der Text bei `max-height: 16px` unten ab (Unterlänge von «g» in «Ernährung», «Training»)?
5. iPhone mit Home-Balken (Safe Area 34 px): Abstand Dock zur Unterkante = 10 + 34 px?
6. Offene Tastatur: Nav versteckt (`mobile.css` um Zeile 364), danach wieder da?
7. `prefers-contrast: more` und `prefers-reduced-transparency`: Dock ohne Blur noch abgegrenzt?
8. Altes Gerät / CPU-Drosselung 4×: ruckelt `backdrop-filter: blur(16px)` beim Scrollen und beim Wechsel normal ↔ kompakt?

**RED UI: NICHT OK** (keine eigenen Bilder, daher kein OK möglich)

| Ort | Fehler | Schwere | Lösung |
|---|---|---|---|
| Bottom Nav, «weniger Bewegung» | kein sichtbarer Druck-Zustand (Vorhersage) | stört | Schritt 3: `:active` mit Hintergrund `color-mix(in srgb, var(--text) 8%, transparent)` statt nur `scale` |
| Bottom Nav, 320 px | «Ernährung» wohl schon bei 10 px knapp, bei 12 px zu breit (Vorhersage) | stört | messen; dann Label kürzen oder Platz schaffen |
| Selektion | Radius 18 statt konzentrisch 17 px (24 − 6 − 1) | klein / angenommen | bleibt mit Absicht bei `--radius-lg` (18 px), kein `calc()` |

Nicht geprüft: alles, was Bilder oder Laufzeit braucht (Verdeckung, Abschneiden, Unterlängen, Ruckeln, Kontrast auf Glas).

### Richtigstellung helle Semantikfarben

Eine frühere Meldung nannte für das helle Thema falsche Werte. Gültig sind laut `src/styles/tokens.css:134-136` (**bestätigt** per Grep am 2026-12-30 auf `39999a6d`: `#15803d`, `#b45309`, `#0369a1` gelten):

| Token | Wert | Kontrast auf Weiss / auf `#f4f4f5` |
|---|---|---|
| `--success` | `#15803d` | ≈ 5,0 / 4,6 : 1 |
| `--warning` | `#b45309` | ≈ 5,0 / 4,6 : 1 |
| `--info` | `#0369a1` | ≈ 5,9 / 5,4 : 1 |

Absichtlich dunkler als die Vorgabe `#16a34a` / `#d97706` / `#0284c7`, weil diese auf Weiss nur ≈ 3,3 / 3,2 / 4,1 : 1 erreichen und die Farben auch als Text dienen. Die Stelle der falschen Meldung wurde in diesem Ordner nicht gefunden (wohl nur im Chat).

**Nächster Schritt:** Schritt mit Befehlsausführung: die «Lauf-Anleitung» oben abarbeiten und alle Zahlen in die Tabelle «Befehle» eintragen; die Vorhersagen in «Aus dem CSS abgeleitet» danach durch Messwerte aus `nav-messung.json` ersetzen und jedes Bild ansehen. Zusätzlich als Testfälle: Tastatur offen und wieder zu (Nav weg und zurück), Browser-Zoom 200 % (Unterlängen bei `max-height: 16px`), CPU 4× gedrosselt (Blur beim Wechsel normal ↔ kompakt). *Korrektur 2026-12-30:* Schritt 3 läuft nach Beschluss parallel und gilt erst als fertig, wenn der Systemlauf grün ist. Der `setNotes.ts`-Fix steht schon (Ausnahmezeile, `dec92b3d`), der #18-Fix ist dafür nicht mehr Voraussetzung.

## 2026-12-30 — Schritt 3: Lint-Fehler `setNotes.ts` (geprüft, nicht gelaufen)

- **Änderung:** `src/services/workout/setNotes.ts` bekommt direkt über `.replace(/[\u0000-\u001f\u007f]/g, " ")` die Zeile `// eslint-disable-next-line no-control-regex -- control characters are stripped intentionally from set notes`. Regex, `SET_NOTE_MAX_LENGTH` und `setNotes.test.ts` unverändert.
- **Herkunft:** selbst geschrieben, nicht aus PR #18. Der Diff von #18 an `setNotes.ts` liess sich ohne Befehlsausführung nicht lesen; im Worktree und in `.red-loop-anhang/` liegt kein Inhalt davon. Die gekürzte Rückmeldung des Besitzers («statt value.replace(/[\u0000-\…») deutet an, dass #18 den Regex **ersetzt** statt eine Ausnahmezeile zu setzen. Vermutung, nicht geprüft.
- **Folge:** Beim späteren Merge von #18 gibt es in `setNotes.ts` vermutlich einen kleinen Konflikt. Dann eine der beiden Fassungen nehmen, nicht beide.
- **Beschluss:** Ausnahmezeile statt Umbau, weil das Verhalten absichtlich so ist und so sicher gleich bleibt. Die Aussage «`eslint-disable` wäre Pflaster» (Abschnitt #20 gegen rote Tests) ist korrigiert. Die Zeile «kein `eslint-disable` unter `src/`» im Abschnitt Root-PWA Build ist ab jetzt historisch.
- **Offener Widerspruch:** `tools/pr-abgleich-rote-tests.mjs:298` meldet eine Ausnahmezeile weiter als «Pflaster, nicht Fix». Empfehlung: Text auf «ja (Ausnahmezeile)» ändern. Nicht geändert.
- **Lint-Altbestand-Regel oben:** Nach diesem Commit ist `git log main..HEAD -- src/services/workout/setNotes.ts` nicht mehr leer. Erwartet ist jetzt 0 Lint-Fehler.
- **Lauf offen:** `npm run lint`, `npm run typecheck`, `npx vitest run src/services/workout/setNotes.test.ts`. Erst mit grünem Systemlauf fertig.

## 2026-12-30 — Schritt 3: Nav-Druck bei «weniger Bewegung», Radien (geprüft, nicht gelaufen)

Korrektur zum Stand oben: `setNotes.ts` ist erledigt (Commit dec92b3d). Die Radien standen schon fast alle auf Tokens. Offen waren nur der Druck-Ersatz und die Liste.

- **Druck-Ersatz** (`src/styles/mobile.css`): Bei `@media (prefers-reduced-motion: reduce)` und bei `:root[data-reduced-motion="true"]` bekommen `.bottom-nav__item:active` und `.bottom-nav__item[data-pressed="true"]` jetzt `transform: none` und `background: var(--accent-soft)`. Hell und dunkel laufen über den Token (dunkel 0.14, hell 0.10). Die Regeln stehen nach `[aria-current="page"] { background: transparent }` und gewinnen deshalb auch auf dem aktiven Reiter. Statt des älteren Vorschlags `var(--text) 8%` (Tabelle oben) gilt jetzt `--accent-soft`.
- **Radien:** Eine Stelle umgestellt: `components.css` `.segmented__option` von `8px` auf `var(--radius-sm)`. 8px liegt genau 2px vom Token weg, also nicht «mehr als 2px», und muss laut Auftrag umgestellt werden. (Korrektur: Die frühere Fassung dieses Eintrags sagte, jeder feste Wert weiche mehr als 2px ab. Das stimmte für 8px nicht.) Kommentare gesetzt, auf Englisch laut `CLAUDE.md`:
  - `components.css` 5× `999px` → `/* pill, no token on purpose */`
  - `mobile.css` Aktiv-Strich `2px` → `/* tiny active bar, no token on purpose */`
  - **Liste (nicht umgestellt, mehr als 2px weg):** `base.css` Fokus-Ring `4px`: 6px weg von `--radius-sm`.
  - **Offene Frage an den Besitzer:** Konzentrisch wären bei `.segmented__option` 10 − 3 Padding − 0 Rand = 7px. Mit Freigabe `calc(var(--radius-sm) - 3px)` setzen. Bis dahin gilt der Token mit 10px (bei 44px Höhe etwas runder als die Hülle).
- **Nav-Label:** 10.5px / 10px bleiben, bis es Messwerte gibt.
- **Lauf offen:** `npm run typecheck && npm run lint && npm run build`, `node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs … --vorher tools/nav-pruefung.mjs` (Zeilen in der «Lauf-Anleitung» oben; `tools/nav-pruefung.mjs` läuft nicht allein), Bilder vom Druck in hell/dunkel auf aktivem und inaktivem Reiter.

## 2026-12-30 — Schritt 4: Schriftgrössen auf Tokens, Systemlauf und Screenshots (geprüft, nicht gelaufen)

```
Branch: red-loop/d3ce0b0fb2, HEAD a7da8d29 (aus dem Git-Status beim Start; `git rev-parse` nicht gelaufen)
Ziel: Teil 1 (Seiten) und Teil 2 (Token --text-2xl, components.css, mobile.css) prüfen, Systemlauf, Bilder der fünf Hauptseiten.
Tatsächlich ausgeführte Befehle: keine. Dieser Schritt hatte keine Befehlsausführung.
Im Worktree: kein node_modules, kein dist/, in .red-loop-anhang/ nur die Skills, keine Bilder, kein nav-messung.json.
```

### Teil 1 und Teil 2 (statisch, per Grep auf dem Worktree)

| Prüfpunkt | Befund | Stand |
|---|---|---|
| Token `--text-2xl` | `src/styles/tokens.css:75` = `26px` (Reihe: xs 12, sm 13, md 15, lg 17, xl 22, 2xl 26) | steht |
| Fünf Hauptseiten, feste `fontSize: <Zahl>` | `TodayPage.tsx`, `TrainingPage.tsx`, `NutritionPage.tsx`, `MorePage.tsx`: **0** Treffer. `ProgressPage.tsx`: nur SVG `fontSize={12}` (Zeilen 104, 114, 137, 144), bleibt laut Beschluss | steht |
| Fünf Hauptseiten, `fontSize: "var(--text-…)"` | Training 10, Nutrition 8, Today 6, Progress 4, More 0 (MorePage hat keine Inline-Schrift, nur Klassen) | steht |
| `components.css` / `mobile.css` / `base.css`, feste `font-size` | nur noch `16px` (Eingaben: `base.css:30`, `:63`, `components.css:10`, `:339`) und Nav-Label `10.5px` / `10px` (`mobile.css:98`, `:170`). Alles beabsichtigt | steht |
| Andere Seiten (nicht Teil des Schritts) | ≈ 130 feste Inline-Werte bleiben, z. B. `WorkoutPage.tsx`, `BackupPage.tsx`, `ScanPage.tsx`, `OnboardingPage.tsx`, `RecipesPage.tsx`. Häufigste Werte 14 und 13. Folgeschritt, nicht hier | offen (bewusst) |
| Dateien ausserhalb der Teillisten | `index.html` (siehe «Offener Punkt» unten). `git diff --stat main..HEAD` nicht gelaufen, darum keine vollständige Liste | teilweise geprüft |

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand | Quelle |
|---|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen | – |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartet: 0 Fehler (Ausnahmezeile `setNotes.ts:10` steht) | – |
| `npm run build` | – | – | – | Initial-JS, CSS, Three-Chunk: nicht gemessen | geprüft, nicht gelaufen | – |

Letzter echter Messwert bleibt der des Besitzers auf main `0154d7b5` (typecheck grün, build grün, lint 1 Fehler). Für diesen Branch gibt es **keine** Zahl. Erwartung: typecheck grün, weil nur String-Werte in `style`-Objekten getauscht wurden; build grün, weil CSS-Variablen nicht geprüft werden; Bundle-Grössen ohne messbare Änderung (gleiche Zahl an Bytes ± Namen).

### Screenshots Hauptseiten

Bilder: **keine**. Das Modul steht bereit: `scripts/red-ui/hauptseiten.mjs` (6 Routen × hell/dunkel × oben/unten = 24 Varianten je Fenster, bei `--fenster 320x568@2,390x844@3` also 48 Bilder). Es seedet Demo-Daten nur am Dev-Server (`/src/services/demoData/seed.ts`), am Preview setzt es nur Onboarding und Thema (leere Seiten). Darum beide Läufe:

```
npm run dev                                                        # Fenster 1, Port 5173
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
npm run build ; npm run preview                                    # Fenster 2, Port 4173
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/ --aus .red-loop-anhang/hauptseiten-leer --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
```

Hinweis für den Lauf: `hauptseiten.mjs` wartet, bis `.boot-fallback` aus `index.html` weg ist und `body` eine Hintergrundfarbe hat. Ohne das gab es früher weisse Leerbilder.

**Aus dem Code abgeleitet (Vorhersage, kein Messwert):**

| Ort | Rechnung | Urteil (Vorhersage) |
|---|---|---|
| Datum `NutritionPage.tsx:287` | Breite 320 − 2 × 22 (`--content-padding`) = 276. Zwei `.icon-btn` je 44 px, zwei Lücken `--space-2`. Platz ≈ 276 − 88 − 16 = **172 px**. «Donnerstag, 31. Dezember» bei 17 px fett ≈ 210–225 px | **Bricht bei 320 px auf zwei Zeilen** (span ist Flex-Kind, kein `nowrap`). Nicht abgeschnitten, nicht verdeckt, aber die Pfeile stehen dann neben zwei Zeilen. Bei 390 px: Platz ≈ 242 px, passt knapp auf eine Zeile. «Heute» passt immer. Unverändert durch 14 → 15, weil der Wert schon `--text-lg` ist. |
| Karte «Aktiver Plan» `TrainingPage.tsx:212-237` | Name 17 px fett mit `overflowWrap: anywhere` (Zeile 216). Zeile 217, 221, 231, 236 jetzt 15 px statt 14 px | Langer Name ohne Leerzeichen bricht innerhalb des Worts, läuft nicht über. Bei Einheit mit 0 Übungen erscheinen Zeile 221 («Nächste Einheit … · 0 Übungen») **und** Zeile 236 («Diese Einheit hat noch keine Übungen …») zusammen. Das ist gewollt (Hinweis plus Handlung), kein Doppel. Zeile 231 erscheint nur ohne Einheit, nie zusammen mit 236. |
| Text über der Bottom Nav | `mobile.css:13-14`: Content-Padding unten = 76 + Safe-Bottom + 40 px. FAB sitzt 24 px über der Nav (`components.css:635`), 56 px hoch | Letzter Text liegt **40 px über der Nav**, nicht verdeckt. Auf Seiten mit FAB kann der FAB die rechte Seite der letzten Zeile verdecken (FAB-Oberkante 80 px über der Nav, Padding nur 40 px). Welche Hauptseite einen FAB hat: in `src/features` kein `className="fab"` gefunden, vermutlich über eine Komponente. **Am Bild «unten» prüfen.** |
| Kontrast hell `--text-muted` | `#52525b` auf `--surface` hell, 15 px normal | ≈ 7 : 1 auf Weiss, bleibt über 4,5 : 1. Grössere Schrift ändert den Kontrast nicht. |
| 14 → 15 px allgemein | Zeilen werden ≈ 7 % breiter | Ein Umbruch mehr möglich bei Listenzeilen mit Zahl rechts (`list-row`). Nichts fest begrenzt (`max-height`) ausser dem Nav-Label, das nicht geändert wurde. |

### Nav-Messung

`tools/nav-pruefung.mjs` liegt im Worktree, **nicht gelaufen**. Befehle stehen in der «Lauf-Anleitung» oben (Zeilen mit Port 4173, `--ruhig`, `/today` und `/nutrition`). Es gibt keine `nav-messung.json`. Darum **keine Entscheidung zum Nav-Label**: 10,5 px / 10 px bleiben. Die Vorhersage aus Schritt 2 (320 px: «Ernährung» bei 12 px passt nicht, bei 390 px knapp) ist weder bestätigt noch widerlegt.

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, darum kein OK möglich)

| Ort | Fehler | Schwere | Lösung |
|---|---|---|---|
| Ernährung, 320 px, Datum | «Donnerstag, 31. Dezember» bricht zwischen den Pfeilen auf zwei Zeilen (Vorhersage) | stört | messen; wenn bestätigt: Kurzform «Do., 31. Dez.» unter 360 px oder Pfeile und Datum in zwei Reihen |
| Seiten mit FAB, Position unten | FAB kann letzte Zeile rechts verdecken, Padding 40 px < FAB-Oberkante 80 px (Vorhersage) | stört | messen; wenn bestätigt: Padding unten auf `+ 96px` auf Seiten mit FAB |
| Bottom Nav, 320 px | «Ernährung» bei 10 px knapp (offen aus Schritt 2) | stört | Nav-Messung laufen lassen |
| Hellmodus, Start | kurzer dunkler Blitz aus `index.html:24` (siehe offener Punkt) | klein | Schritt 6 |

Nicht geprüft: alles, was Bilder oder Laufzeit braucht. Kein Bild wurde geöffnet.

### Offener Punkt: `index.html` (Herkunft unklar, kommt in Schritt 6)

`index.html:20-26` enthält einen Boot-Fallback: `:where(html) { background: #0f1012; color-scheme: dark; }` und `:where(.boot-fallback)` mit Text «RED Fit lädt …» in `#root` (Zeile 30). Der Kommentar sagt, `base.css` gewinne wegen Spezifität 0 immer. Das stimmt für die Farbe, **aber erst, wenn die CSS geladen ist**: Im Hellmodus ist die Seite bis dahin dunkel und wechselt dann auf hell, das ist der kurze dunkle Blitz. Auch `color-scheme: dark` färbt Rollbalken und Formularelemente bis zum Laden dunkel. Herkunft: nicht in den Teillisten von Schritt 2 bis 4, kein Eintrag in diesem Dokument, `git log -- index.html` nicht gelaufen. `scripts/red-ui/hauptseiten.mjs:43-51` und `:119-128` kennen den Fallback schon, die Änderung ist also älter als dieses Skript oder gleichzeitig entstanden. **Nicht in Schritt 4 anfassen.** In Schritt 6: Herkunft per `git log`, Dauer des Blitzes messen (CPU 4× gedrosselt, kalter Dev-Server), dann entscheiden: Thema aus `localStorage` im Inline-Skript lesen oder Fallback neutral (`color-scheme: light dark`).

### Agent Tester: Fälle für den Lauf

1. **Leer:** Preview (Port 4173), frische Datenbank, alle fünf Seiten bei 320 px hell. Leerzustände bei 15 px noch in der Karte, kein Text unter dem Kartenrand?
2. **Voll:** Dev-Server mit Demo-Daten. Zusätzlich von Hand: Ernährung 30 Einträge an einem Tag, Training mit Planname aus 60 Zeichen ohne Leerzeichen (`overflowWrap: anywhere` greift?), Fortschritt mit 12 Monaten Gewicht (SVG-Achsen 12 px überlappen?).
3. **Datum:** `/nutrition`, Tag auf den 31. stellen (Pfeil «Nächster Tag» bis «Donnerstag, 31. Dezember»), 320 px. Zwei Zeilen oder eine?
4. **Unten:** Jede Seite ans Ende gescrollt, 320 und 390 px. Liegt die letzte Zeile hinter Nav oder FAB? `hauptseiten.mjs` macht das Bild «unten» von selbst.
5. **Zoom 200 % / Dynamic Type gross:** Nav-Label `max-height: 16px`: Unterlänge von «g» in «Ernährung», «Training» abgeschnitten?
6. **Langsam:** CPU 4× gedrosselt, Dev-Server kalt, Hellmodus. Wie lange ist die Seite dunkel? Zeit notieren für Schritt 6.
7. **Theme-Wechsel** hell → dunkel bei offener Seite: springt keine Schrift (alles Tokens, erwartet: nein).
8. **Komma-Eingabe** «80,5» im Gewichtsfeld (16 px bleibt): kein iOS-Zoom, Wert wird gespeichert.
9. **Altes Gerät (iPhone 8, iOS 15):** `:where()` in `index.html` gibt es seit Safari 14, `--accent-soft` ist `rgba(…)` (`tokens.css:82`, `:155`), also ohne `color-mix()` und überall sicher. Offen bleibt `backdrop-filter: blur(16px)` auf der Nav: ruckelt es beim Scrollen auf einem iPhone 8?
10. **Zweimal schnell «Vorheriger Tag»** auf Ernährung: Datum springt zwei Tage, Einträge laden ohne Flackern (`LoadingState` kurz sichtbar?).

### Gegencheck der Vorhersagen aus Schritt 2

Keine Messwerte, darum kein Gegencheck möglich. Die Lint-Erwartung «0 Fehler» bleibt **unbestätigt**. Die Tabellen «Aus dem CSS abgeleitet» (Schritt 2) und «Aus dem Code abgeleitet» (oben) sind weiterhin Vorhersagen.

**Status Schritt 4: geprüft, nicht gelaufen.** Teil 1 und Teil 2 stehen im Code. Fertig ist Schritt 4 erst mit Exit 0 bei allen drei Befehlen, 48 + 48 Bildern angesehen und Nav-Messung gelesen.

**Nächster Schritt:** Ein Schritt mit Befehlsausführung arbeitet die Befehle oben ab und ersetzt in diesem Block jede Zeile «geprüft, nicht gelaufen» und jede «Vorhersage» durch Zahl und Quelle. Erst danach Meldung an ChatGPT «Tokens stehen, Build grün».

## 2026-12-30 — Schritt 4, zweiter Anlauf: Systemlauf und Sichtprüfung (geprüft, nicht gelaufen)

```
Branch: red-loop/cbdf4c8a40, HEAD 54249a83 (Git-Status beim Start; `git rev-parse` nicht gelaufen)
Auftrag: typecheck, lint, build laufen lassen; Bilder 320/390 px hell/dunkel; Nav-Messung; Datum 31. Dezember; FAB.
Tatsächlich ausgeführte Befehle: keine. Auch dieser Schritt hatte keine Befehlsausführung (Rolle «Programmierer ohne Befehle»).
Im Worktree: kein node_modules, kein dist/, keine Bilder, kein nav-messung.json. In .red-loop-anhang/ nur die Skills.
```

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand |
|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartet 0 Fehler (`setNotes.ts:10` Ausnahmezeile steht) |
| `npm run build` | – | – | – | Initial-JS / CSS / Three-Chunk: nicht gemessen | geprüft, nicht gelaufen |

Bilder: **keine**. Nav-Messung: **keine** `nav-messung.json`. Es gilt weiter die Lauf-Anleitung oben (Ports 5173 und 4173, `--fenster 320x568@2,390x844@3`).

### Was in diesem Anlauf geändert wurde (ohne Lauf, aus der Geometrie)

| Datei | Änderung | Grund |
|---|---|---|
| `src/styles/mobile.css:13-17` | Content-Padding unten `+ 40px` → `+ 96px`, mit Kommentar | Kein Messwert nötig: FAB-Unterkante liegt 24 px über der Nav (`components.css:635`), Höhe 56 px, Oberkante also 80 px über der Nav. 40 px Padding heisst: die letzten 40 px Inhalt liegen rechts unter dem FAB. Der FAB steht auf allen fünf Hauptseiten (`AppShell.tsx:86`, `QuickLogButton`), darum global. 96 = 80 + 16 Luft. Desktop ab 1024 px hat eigenes Padding 90 px (`mobile.css:369`), unverändert. Vollbild-Routen (`--full`) unverändert, dort gibt es keinen FAB. |
| `scripts/red-ui/hauptseiten.mjs` | Neue Varianten `ernaehrung-datum-dunkel` / `-hell`: öffnet `/nutrition`, klickt «Nächster Tag», bis «Donnerstag, 31. Dezember» steht. Kopfzeile auf `320x568@2,390x844@3` korrigiert. | Vorher stellte kein Skript den Tag auf den 31. Nur Testcode, kein `src/`. Jetzt 26 Varianten je Fenster, also 52 Bilder je Lauf. |

Nicht geändert: `NutritionPage.tsx:287` (Datum), `SettingsPage.tsx:259` / `:267` (TSX, geht an ChatGPT), Nav-Label 10.5 px / 10 px (ohne Messwert keine Entscheidung).

### Erwartung für den Lauf (Vorhersage, kein Messwert)

- `unten.letzterInhaltVerdeckt` in `nav-messung.json` muss nach der Padding-Änderung `false` und `luftZurNav` ≈ 96 sein (vorher ≈ 40). Misst nav-pruefung nur gegen die Nav, nicht gegen den FAB; den FAB am Bild «unten» ansehen.
- Datum bei 320 px: Platz ≈ 172 px, Text ≈ 210–225 px → zwei Zeilen. Wenn das Bild `ernaehrung-datum-*` bei 320 px das bestätigt: Meldung an ChatGPT für `NutritionPage.tsx:287` (Kurzform «Do., 31. Dez.» unter 360 px oder `whiteSpace: nowrap` mit kleinerer Schrift).
- Nav-Label «Ernährung» 320 px: `abgeschnitten` erwartet `false` bei 10 px, `passt12px` erwartet `false`.

### Meldung an ChatGPT (Text, keine gemeinsame Datei)

1. Lint/Build: weiterhin keine Zahl aus diesem Branch. Letzter echter Wert ist der des Besitzers auf main `0154d7b5`.
2. `SettingsPage.tsx:259` `fontSize: 13` → `"var(--text-sm)"`; `:267` `fontSize: 14` → `"var(--text-md)"` (14 → 15, wie die übrigen Seiten).
3. Datum `NutritionPage.tsx:287`: erst nach Bild. Vorhersage zwei Zeilen bei 320 px.
4. Schritt 5 (sechs Training-Dateien, 49 feste Werte, 23 in `WorkoutPage.tsx`) ist weiter **nicht freigegeben**, weil der Systemlauf fehlt.

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, darum kein OK möglich)

| Ort | Fehler | Schwere | Lösung |
|---|---|---|---|
| Alle fünf Hauptseiten, Position unten | FAB verdeckte die letzten 40 px Inhalt rechts (Geometrie, kein Bild) | stört | **behoben** in `mobile.css` (+ 96px); am Bild «unten» bestätigen |
| Ernährung, 320 px, Datum | «Donnerstag, 31. Dezember» bricht zwischen den Pfeilen (Vorhersage) | stört | Bild `ernaehrung-datum-*` bei 320 px; wenn bestätigt → ChatGPT, TSX |
| Bottom Nav, 320 px | «Ernährung» bei 10 px knapp (offen aus Schritt 2) | stört | Nav-Messung laufen lassen |
| Hellmodus, Start | dunkler Blitz aus `index.html:24` | klein | Schritt 6 |

Nicht geprüft: alles, was Bilder oder Laufzeit braucht. Kein Bild geöffnet, kein Befehl gelaufen.

### Agent Tester: Fälle (ergänzt, alle offen)

Fälle 1–10 aus dem Block oben bleiben offen. Neu dazu:

11. **FAB nach Padding-Fix:** Jede Hauptseite ans Ende gescrollt, 320 und 390 px. Liegt unter dem FAB jetzt nur noch Leerraum? Und wird die Seite nicht unnötig lang, wenn der Inhalt kurz ist (Heute leer bei 320×568)?
12. **Tastatur offen:** Eingabefeld auf Ernährung fokussiert (Tastatur > 140 px): FAB und Nav verschwinden (`app-shell--keyboard-open`), Padding bleibt 96 px → unten 96 px Leerraum sichtbar? Stört das beim Scrollen zur Eingabe?
13. **Datum-Schritte:** 400 Klicks «Nächster Tag» im Skript sind die Obergrenze (nächster Do., 31. Dez. ist 2026). Prüfen, dass die Einträge-Liste pro Klick nicht flackert (`LoadingState`).
14. **Fahren ohne Playwright:** Ohne `node_modules` nimmt fahren.mjs Chrome/Edge; dann kennt `page` kein `locator`. `hauptseiten.mjs` nutzt nur goto, evaluate, click, waitForTimeout → läuft auch so. Prüfen.
15. **Preview ohne Demo-Daten:** `/src/...` wird am Preview nicht ausgeliefert, Seed fällt auf IndexedDB zurück. Datenbank-Name `red-fit` stimmt mit `database.ts:22` überein (per Grep bestätigt). Offen bleibt, ob die Stores `metadata` und `settings` am Preview schon existieren, bevor das Skript schreibt; sonst «Weitergeleitet nach /onboarding».

**Status Schritt 4: geprüft, nicht gelaufen.** Neu im Code: FAB-Padding und Datum-Variante. Fertig erst mit Exit 0 bei allen drei Befehlen, 52 + 52 Bildern angesehen und Nav-Messung gelesen.

## 2026-12-30 — Schritt 4, dritter Anlauf (Fehlerbehebung): Systemlauf weiter offen, Messung ergänzt (geprüft, nicht gelaufen)

```
Branch: red-loop/cbdf4c8a40, HEAD d73c075f (Git-Status beim Start; `git rev-parse` nicht gelaufen)
Befund davor: FEHLER. Kernauftrag (typecheck, lint, build, Bilder 320/390 px, Nav-Messung) nicht erfüllt, Fix ohne Bild.
Tatsächlich ausgeführte Befehle: keine. Auch die Fehlerbehebungs-Rolle hatte keine Befehlsausführung.
Im Worktree (per Glob geprüft): kein node_modules, kein dist/, kein *.png, kein nav-messung.json, kein hauptseiten-messung.json.
```

**Ehrlich:** Der Befund «Lauf fehlt vollständig» ist richtig und bleibt bestehen. Ohne Shell kann ihn kein Schritt dieser Art beheben. Was hier behoben wurde, ist die zweite Lücke: Bisher hätte selbst ein Lauf die drei Sichtfragen nur über Pixel beantwortet. Jetzt liefern beide Skripte Zahlen dazu, die man am Bild bestätigt.

### Geändert in diesem Anlauf (nur Testcode, kein `src/`)

| Datei | Änderung | Grund |
|---|---|---|
| `tools/nav-pruefung.mjs` (`missUnten`) | Neues Feld `unten.fab`: Position, Grösse, `luftZurNav` (Soll 24), `luftZumInhalt` (Soll ≥ 16 nach dem 96-px-Padding, vorher ≈ −40), `letzterInhaltVerdeckt` (Inhalt unterhalb der FAB-Oberkante **und** rechts von der FAB-Linken). `null`, wenn der FAB versteckt ist (Tastatur) oder fehlt. | Der Befund nannte: nav-pruefung misst nur gegen die Nav, der FAB fehlt. Die Frage «Verdeckt der FAB die letzte Zeile?» hat jetzt einen Messwert. |
| `scripts/red-ui/hauptseiten.mjs` | Neue Funktion `messe`: schreibt je Variante und Fenster eine Zeile in `<aus>/hauptseiten-messung.json` mit `rollbalken` (Seitenhöhe > Fensterhöhe), `luftZurNav`, `fab.letzterInhaltVerdeckt`, `datum.zeilen` (Höhe ÷ Zeilenhöhe) und `navLabels[].abgeschnitten` / `.zeilen`. Konsole: `MESSUNG <variante> <fenster>: …` mit Warnungen. Lokale Variable `path` in `open` zu `pfad` umbenannt, weil `node:path` jetzt importiert ist. | Tester-Fall 11 (Rollbalken bei kurzem Inhalt), Datum-Frage und Nav-Label-Frage bekommen Zahlen aus demselben Lauf wie die Bilder. |
| `scripts/red-ui/hauptseiten.mjs` (Kommentar) | Schleife «Nächster Tag»: 400 × 120 ms ≈ 48 s Obergrenze. `fahren.mjs:42` hat nur 30 s für das erste `goto`, **kein** Zeitlimit je Variante. Die Variante bricht also nicht ab. Normalfall nach dem 2026-12-30 ist ein Klick (31.12.2026 ist ein Donnerstag). | Tester-Fall aus dem Befund geprüft, per Lesen von `fahren.mjs:36-53`. |

Nicht geändert: `src/styles/mobile.css` (96 px bleibt, Begründung unten), `NutritionPage.tsx:287`, `SettingsPage.tsx:259/267` (ChatGPT), Nav-Label 10.5 px.

### Padding 96 px: Prüfung der Nebenwirkungen aus dem Code (keine Bilder)

- **Kurzer Inhalt, 320×568 (Fall 11):** `.app-shell` hat `min-height: 100dvh`, `.app-shell__content` ist `flex: 1` mit `box-sizing: border-box` (`base.css:5`). Das Padding liegt also **innerhalb** der Mindesthöhe. Ein Rollbalken entsteht erst, wenn Kopf (16 px + Safe-Top) + Inhalt + 76 + 96 px > 568 px, also ab etwa 380 px echtem Inhalt. Vorher lag die Grenze bei etwa 436 px. Leere Heute-Seite: Vorhersage **kein** Rollbalken, aber das ist eine Rechnung. Messwert: `rollbalken` in `hauptseiten-messung.json`, Variante `heute-*-oben` am Preview (Port 4173, leere Datenbank).
- **Tastatur offen (Fall 12):** `mobile.css:390-396` versteckt Nav und FAB nur mit `visibility: hidden`; das Padding bleibt. Das war vorher auch so (76 + 40 px), jetzt 76 + 96 px Leerraum. Ein Kürzen des Paddings bei `.app-shell--keyboard-open` würde den Scroll-Offset beim Öffnen der Tastatur springen lassen (Seitenhöhe ändert sich im Moment des Fokus). **Darum bewusst nicht geändert.** Am Gerät prüfen: Eingabe auf Ernährung fokussieren, nach unten scrollen, stört der Leerraum?
- **Desktop ab 1024 px:** `mobile.css:369-373` setzt eigenes Padding 90 px, `.fab` bei `bottom: 24px` (`:379-382`). FAB-Oberkante 80 px, Padding 90 px: 10 px Luft, kein Regress durch die Änderung, weil der Mobile-Wert dort überschrieben wird. Kein Bild dazu.

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand |
|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartet 0 Fehler (`setNotes.ts:10` Ausnahmezeile steht) |
| `npm run build` | – | – | – | Initial-JS / CSS / Three-Chunk: nicht gemessen | geprüft, nicht gelaufen |
| `npm test` | – | – | – | – | geprüft, nicht gelaufen. Erwartet nach Besitzer-Messung auf main: 6 rot in `photoBackupService.test.ts` («asset.blob.arrayBuffer is not a function»). Lösung liegt in PR #18 (4 Dateien, Wort für Wort). Ohne Git-Zugriff hier nicht übernehmbar; **nicht** eigenständig nachgebaut, sonst Konflikt mit #18. |

Bilder: **keine**. Messdateien: **keine**.

### Lauf-Anleitung (für den Schritt mit Shell, unverändert plus Messdateien)

```
npm run typecheck ; npm run lint ; npm run build        # Exit-Codes, Fehler, Warnungen, Grössen aus der Vite-Ausgabe
npm run dev                                             # Fenster 1, Port 5173 (Demo-Daten)
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
npm run preview                                         # Fenster 2, Port 4173 (leer)
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/ --aus .red-loop-anhang/hauptseiten-leer --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today --aus .red-loop-anhang/nav-bilder --projekt . --vorher tools/nav-pruefung.mjs --fenster 320x568@2,390x844@3
```

Danach lesen: `.red-loop-anhang/hauptseiten/hauptseiten-messung.json` (52 Zeilen), `.red-loop-anhang/hauptseiten-leer/hauptseiten-messung.json` (52 Zeilen), `.red-loop-anhang/nav-bilder/nav-messung.json`. Jede Warnung «FAB verdeckt», «Datum auf 2 Zeilen», «Nav-Label abgeschnitten» am zugehörigen PNG öffnen und bestätigen oder verwerfen. Erst dann die Tabelle oben ausfüllen.

### Agent Tester: Fälle (Nummern laufen weiter, alle offen)

16. **Messung gegen Bild:** `datum.zeilen` = 2 bei 320 px, aber im Bild steht nur eine Zeile? Dann stimmt die Zeilenhöhe (`line-height: normal` liefert `NaN` → `zeilen: null`). Dann `datum.hoehe` mit 17 px × 1,3 ≈ 22 px vergleichen.
17. **FAB-Messung ohne Inhalt:** Preview mit leerer Datenbank, Seite «Mehr» oder «Einstellungen»: Ist das letzte Kind von `.app-shell__content` eine Karte, die bis an den Rand reicht? Sonst misst `luftZumInhalt` gegen ein kurzes Element links, und der FAB rechts ist frei, obwohl die Karte darüber lang ist. Am Bild «unten» gegenprüfen.
18. **Drei Fenster gleichzeitig** (`fahren.mjs:53`): Drei Kontexte seeden parallel in je eine eigene IndexedDB. Am Dev-Server gleichzeitig drei `import("/src/services/demoData/seed.ts")`. Ist der Dev-Server kalt, dauert der erste Import länger als 20 s (`waitFor`-Limit in `hauptseiten.mjs`)? Dann einmal vorher die Seite im Browser öffnen oder das Limit erhöhen.
19. **Chrome ohne Playwright:** `hauptseiten.mjs` nutzt `page.click` (im Fallback vorhanden) und kein `locator`. `nav-pruefung.mjs` nutzt `page.mouse.move/down/up` (im Fallback vorhanden). Beide laufen ohne `node_modules`; prüfen, ob der Fallback `page.evaluate` mit String-Argument versteht (`hauptseiten.mjs` `waitFor` mit `data-theme`-String).
20. **Datum-Variante bei 390 px:** Vorhersage eine Zeile, Platz ≈ 242 px. `datum.breite` muss ≤ 242 sein; liegt er bei 235–242, ist er auf einem iPhone mit grösserer Systemschrift zwei Zeilen. Dann trotzdem Kurzform an ChatGPT melden.
21. **Tastatur offen (iPhone, nicht Playwright):** Ernährung, Eingabe «Gramm» fokussieren, nach unten scrollen: 172 px Leerraum (76 + 96) unter dem letzten Eintrag. Stört das? Wenn ja, Fix mit Scroll-Sprung-Test, nicht blind.

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, kein Befehl gelaufen; die Tabelle aus dem zweiten Anlauf gilt unverändert)

Nicht geprüft: alles, was Bilder oder Laufzeit braucht. Neu geprüft, nur per Lesen: `fahren.mjs` hat kein Varianten-Zeitlimit; `min-height`/`box-sizing` für Fall 11; Desktop-Padding für Fall «ab 1024 px».

**Status Schritt 4: geprüft, nicht gelaufen.** Behoben wurde nur, was ohne Shell geht: beide Skripte messen jetzt FAB, Datum, Nav-Label und Rollbalken. Der Lauf selbst steht weiterhin aus und braucht einen Schritt mit Befehlsausführung oder den Besitzer. Schritt 5 bleibt **nicht freigegeben**.

## 2026-12-30 — Schritt 4, vierter Anlauf (Fehlerbehebung): zwei Skriptfehler behoben, Systemlauf weiter offen (geprüft, nicht gelaufen)

```
Branch: red-loop/cbdf4c8a40, HEAD a18d2b6a (Git-Status beim Start)
Befund davor: FEHLER. Zwei echte Fehler in den Prüfskripten, Kernauftrag (Befehle, Bilder) weiterhin nicht gelaufen.
Tatsächlich ausgeführte Befehle: keine (Rolle ohne Shell).
Geändert: scripts/red-ui/hauptseiten.mjs, tools/nav-pruefung.mjs, diese Datei. Kein src/, kein CSS.
```

### Fehler 1: Datum-Variante bricht ab 2027-01-01 ab

**Ursache:** `openNutritionDate` klickte nur vorwärts und verlangte wörtlich «Donnerstag, 31. Dezember». Nächster Treffer nach dem 31.12.2026 ist der 31.12.2037, also rund 4000 Klicks bei erlaubten 400. Beide Datum-Varianten in beiden Fenstern wären ab morgen «ging nicht».

**Fix (nur Skript, `NutritionPage.tsx` unverändert):**
- `naechsterDonnerstag31()` rechnet in Node den nächsten «Donnerstag, 31.» in beide Richtungen (±400 Tage). Ein Dezember-Treffer in Reichweite gewinnt, sonst der nächste Monat mit 31 Tagen. Node und App laufen auf derselben Maschine mit demselben lokalen Datum.
- Klick auf «Nächster Tag» oder «Vorheriger Tag», 60 ms Abstand. Grösste Lücke zwischen zwei Donnerstag-31ern: 2026-12-31 → 2028-08-31 (609 Tage), also höchstens ≈ 305 Klicks ≈ 18 s.
- Danach Prüfung, dass das Label mit «Donnerstag, 31.» beginnt, sonst `throw` mit Ist-Text.
- Neu in der Messung: `datum.zielBreite` = Breite von «Donnerstag, 31. Dezember» per Canvas in der Schrift des Spans, `datum.platz` = Spanbreite, `datum.zielPasst`. Damit beantwortet jeder Lauf die 320-px-Frage für den längsten Text, egal welcher Monat im Bild steht. Konsole warnt: «‹Donnerstag, 31. Dezember› braucht X px, Platz Y px».

Hinweis zum Befund: «31. September» gibt es nicht (30 Tage). Monate mit 31 Tagen: Januar, März, Mai, Juli, August, Oktober, Dezember. Dezember ist der längste Name davon, Oktober einen Buchstaben kürzer.

### Fehler 2: Messdateien wachsen mit jedem Lauf

**Ursache:** `appendFileSync` ohne Leeren. Zweiter Lauf: 104 statt 52 Zeilen in `hauptseiten-messung.json`, 40 statt 20 in `nav-messung.json`. Alte und neue Werte gemischt.

**Fix:** Beide Skripte löschen ihre Messdatei einmal beim Modul-Import (`fs.rmSync(..., { force: true })`). Nicht im `vorher`-Export: `fahren.mjs:43` ruft `vorher` je Variante und Fenster auf, `fahren.mjs:17` importiert das Modul genau einmal. Folge für nav-pruefung: je URL (`/today`, `/nutrition`, `/settings`) ein eigener `--aus`-Ordner, sonst verschwindet die vorige Messung. Das war ohnehin nötig, weil die PNG-Namen die URL nicht enthalten und sich sonst überschreiben. Kopfkommentar angepasst.

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand |
|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Die .mjs-Skripte fallen nicht unter lint (nur `**/*.{ts,tsx}`) |
| `npm run build` | – | – | – | Initial-JS / CSS / Three-Chunk: nicht gemessen | geprüft, nicht gelaufen |
| `npm test` | – | – | – | – | geprüft, nicht gelaufen. Erwartung wie dritter Anlauf (6 rot in `photoBackupService.test.ts`, Lösung in PR #18) |

Bilder: **keine**. Messdateien: **keine**. Lauf-Anleitung aus dem dritten Anlauf gilt unverändert; für nav-pruefung je URL ein eigener `--aus`.

### Agent Tester: Fälle (Nummern laufen weiter, alle offen)

22. **Lauf am 2027-01-02:** `ernaehrung-datum-*` muss in beiden Fenstern ein Bild liefern. Erwartet: 2 Klicks zurück auf «Donnerstag, 31. Dezember» (2026-12-31 liegt in Reichweite und Dezember gewinnt).
23. **Lauf am 2028-01-15:** 2026-12-31 liegt 380 Tage zurück (in Reichweite), 2028-08-31 liegt 229 Tage voraus. Dezember gewinnt trotz weiterem Weg: 380 Klicks zurück ≈ 23 s. Variante darf nicht abbrechen; `fahren.mjs` hat kein Varianten-Zeitlimit. Lauf am 2028-02-01: Dezember 2026 ist 397 Tage zurück, ausser Reichweite, dann 2028-08-31 mit 212 Klicks vorwärts und Label «Donnerstag, 31. August»; `datum.zielBreite` liefert trotzdem den Dezember-Wert.
24. **Zwei Läufe hintereinander ohne Löschen von `.red-loop-anhang/hauptseiten`:** `hauptseiten-messung.json` muss 52 Zeilen behalten, `nav-messung.json` 20 (8 Varianten × 2 Fenster + 2 Pfadcheck-Zeilen je Fenster = 20).
25. **Drei Fenster parallel, Datei beim Import gelöscht:** Löschung passiert vor dem ersten `newPage`, kein Kontext verliert Zeilen. Zählen.
26. **Datum-Variante am Preview mit leerer Datenbank, 320 px:** `datum.zeilen` ist vermutlich `null` (`line-height: normal`). Dann zählen `datum.hoehe` (≈ 22 px = eine Zeile) und `datum.zielPasst`. Beides gegen das PNG.
27. **Heute leer bei 320×568 am Preview:** `rollbalken` muss `false` sein (Rechnung dritter Anlauf, Padding 96 px). Ist er `true`, das 96-px-Padding in `mobile.css:17` ansehen, nicht die Seite.
28. **Schnellklick 60 ms:** 305 Klicks mit funktionalem `setSelectedDate((d) => addDays(d, 1))` dürfen keinen Schritt verlieren. Die Endprüfung «beginnt mit Donnerstag, 31.» fängt das. Fällt sie, Abstand auf 120 ms setzen und melden.
29. **Datum weit in der Vergangenheit/Zukunft:** `goalRepository.getForDate` und die Live-Queries laufen für ein Datum ohne Daten. Erwartet: leere Mahlzeiten-Liste, kein Fehler in `seitenfehler` im PNG-Eintrag von `funde.json`.

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, kein Befehl gelaufen; die Tabelle aus dem zweiten Anlauf gilt unverändert)

Nicht geprüft: alles, was Bilder oder Laufzeit braucht. Neu geprüft, nur per Lesen: `fahren.mjs:17/43` (Import einmal, `vorher` je Variante), `IconButton` setzt `aria-label` für «Vorheriger Tag» wie für «Nächster Tag» (`NutritionPage.tsx:282/291`), `formatDateGerman` liefert «Wochentag, T. Monat» (`dates.ts:75-77`).

**Status Schritt 4: geprüft, nicht gelaufen.** Beide gemeldeten Skriptfehler sind behoben. Der Lauf selbst steht weiterhin aus und braucht einen Schritt mit Befehlsausführung oder den Besitzer. Schritt 5 bleibt **nicht freigegeben**.

## 2026-12-30 — Schritt 5: SettingsPage-Nachzug und Workout-Komponenten auf Tokens (geprüft, nicht gelaufen)

```
Branch: red-loop/d9ada88f88, HEAD 3ec044d8 (Git-Status beim Start)
Beschluss: Schritt 5 stellt nur den täglichen Workout-Weg um. Claude: sechs Training-Dateien (Commit 3ec044d8, schon im Worktree). ChatGPT: SettingsPage-Nachzug und fünf Komponenten, dieser Eintrag.
Tatsächlich ausgeführte Befehle: keine (Rolle ohne Shell).
Geändert: 6 Dateien in src/, 14 Stellen. Kein CSS, keine Eingabefelder, keine SVG-Attribute, keine 999-Pillen, keine Farben, Breiten, Höhen.
```

### Geänderte Stellen (Tabelle: Schrift 12→xs, 13→sm, 14/15→md, 16-19→lg, 20/22→xl, 26→2xl; Abstand 4/8/12/16/20/24→space-1..6, 2→4, 6→8, 10→12, 14→16, 18→20)

| Datei | Zeile | Vorher | Nachher |
|---|---|---|---|
| `src/features/settings/SettingsPage.tsx` | 259 | `fontSize: 13` | `var(--text-sm)` |
| `src/features/settings/SettingsPage.tsx` | 267 | `fontSize: 14` | `var(--text-md)` (15 px, +1) |
| `src/components/ui/Stepper.tsx` | 58 | `gap: 6` | `var(--space-2)` (8 px, +2) |
| `src/components/workout/PlateCalculatorSheet.tsx` | 42 | `gap: 14` | `var(--space-4)` (16 px, +2) |
| `src/components/workout/PlateCalculatorSheet.tsx` | 55 | `fontSize: 14` | `var(--text-md)` (+1) |
| `src/components/workout/PlateCalculatorSheet.tsx` | 105 | `fontSize: 15` | `var(--text-md)` |
| `src/components/workout/PlateCalculatorSheet.tsx` | 109 | `fontSize: 17` | `var(--text-lg)` |
| `src/components/workout/PlateCalculatorSheet.tsx` | 118 | `fontSize: 13` | `var(--text-sm)` |
| `src/components/workout/PlateCalculatorSheet.tsx` | 118 | `marginTop: 4` | `var(--space-1)` |
| `src/components/layout/QuickLogButton.tsx` | 201 | `marginTop: 12` | `var(--space-3)` |
| `src/components/feedback/states.tsx` | 37 | `gap: 10` | `var(--space-3)` (12 px, +2) |
| `src/components/feedback/ErrorBoundary.tsx` | 36 | `fontSize: 22` | `var(--text-xl)` |
| `src/components/feedback/ErrorBoundary.tsx` | 40 | `gap: 10` | `var(--space-3)` (12 px, +2) |

Zählung vorher per Grep `(fontSize|gap|padding\w*|margin\w*):\s*\d`: SettingsPage 3, Stepper 1, PlateCalculatorSheet 6, QuickLogButton 1, states 1, ErrorBoundary 3 = 15 Treffer, deckungsgleich mit der Planungstabelle (14 umgestellt, Rest Ausnahmen unten). Tokens gegen `src/styles/tokens.css:60-75` geprüft (xs 12, sm 13, md 15, lg 17, xl 22, 2xl 26; space-1..6 = 4/8/12/16/20/24).

### Ausnahmen (bleiben als feste Zahl, mehr als 2 px neben dem Raster oder Zeichnung)

| Datei | Zeile | Wert | Grund |
|---|---|---|---|
| `src/features/settings/SettingsPage.tsx` | 281 | `marginTop: 30` | bekannte Ausnahme aus Schritt 4, 6 px neben space-6 |
| `src/components/workout/PlateCalculatorSheet.tsx` | 70 | `gap: 3` | Scheibengrafik, Breiten/Höhen daneben sind ebenfalls px; wie SVG eine Zeichnung |
| `src/components/feedback/ErrorBoundary.tsx` | 35 | `paddingTop: 80` | weit neben dem Raster, Fehlerseite |

Claudes Training-Dateien (nur gegengelesen, nicht angefasst): nach demselben Grep bleiben in `WorkoutPage.tsx` `paddingBottom: 96` (Z. 571), `fontSize: 44` (Z. 650, Timer-Zahl) und `fontSize: 24` (Z. 678, Seitentitel, 2 px neben xl und 2xl) sowie `margin: 0`/`padding: 0` in `WorkoutPage.tsx` und `ExerciseDetailPage.tsx`. Nullwerte brauchen kein Token.

### Grep pro Datei nach der Umstellung

| Datei | Treffer | Davon Ausnahme |
|---|---|---|
| `SettingsPage.tsx` | 1 | Z. 281 (30) |
| `Stepper.tsx` | 0 | – |
| `PlateCalculatorSheet.tsx` | 1 | Z. 70 (3) |
| `QuickLogButton.tsx` | 0 | – |
| `states.tsx` | 0 | – |
| `ErrorBoundary.tsx` | 1 | Z. 35 (80) |

Keine gemeinsame Datei mit Claude: seine sechs Dateien liegen unter `src/features/training/`, meine unter `src/components/` und `src/features/settings/`. Lint-Fix `setNotes.ts` (eslint-disable-Zeile aus PR #18) ist im Worktree vorhanden (`src/services/workout/setNotes.ts:10`). *Richtigstellung 2026-12-30: Die Ausnahmezeile ist selbst geschrieben (Commit `dec92b3d`), nicht aus #18. Siehe Eintrag «Richtigstellung setNotes.ts» unten.*

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand |
|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen. Erwartung grün: nur String-Literale in `style`-Objekten, `CSSProperties` erlaubt `string` |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartung grün: `setNotes.ts`-Fix ist drin |
| `npm run build` | – | – | – | Initial-JS / CSS / Three-Chunk: nicht gemessen | geprüft, nicht gelaufen |
| Screenshots 320/390 px (`scripts/red-ui/hauptseiten.mjs`) | – | – | – | – | nicht gelaufen. Lauf-Anleitung aus Schritt 4, dritter Anlauf, gilt unverändert |

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, kein Befehl gelaufen)

Aus dem Code geprüft: Alle Änderungen verschieben Werte um höchstens 2 px (Stepper-Gap 6→8, Sheet-Gap 14→16, Skeleton-/Fehler-Gap 10→12, zwei Texte 14→15). Kontrast unverändert (keine Farbe berührt). Touchflächen unverändert (`stepper__btn`, `btn`, `fab` kommen aus CSS). Stepper bei 320 px: zwei Knöpfe plus Eingabe `maxWidth 110` plus Einheit; 2 px mehr Gap sind im Flex-Rest gedeckt, die Eingabe ist `flex: 1`. Eingabe-Schrift bleibt in `stepper__value` (CSS, nicht berührt).

Nicht geprüft: Bilder vom Scheibenrechner, Stepper, Schnell-erfassen-Sheet, Lade-Skeleton und Fehlerseite bei 320 und 390 px. Ob 16 px Gap im Scheibenrechner-Sheet die Sheet-Höhe bei 320×568 über den sichtbaren Bereich schiebt (Rechnung: drei Gaps +6 px, unkritisch, aber nicht gesehen).

### Agent Tester: Fälle (Nummern laufen weiter, alle offen)

30. **Scheibenrechner 320 px, Ziel 137,5 kg, Stange 20:** Scheibenreihe pro Seite 25+25+5+2,5+1,25 muss in einer Zeile stehen; `gap: 3` unverändert, Text «Pro Seite» in `--text-lg`.
31. **Scheibenrechner, Ziel 21 kg:** Hinweistext «nicht ladbar» in `--text-sm` mit `--space-1` Abstand, lesbar auf `--text-muted`.
32. **Stepper 320 px, Wert 142,5 kg:** Eingabe und «kg» bleiben in einer Zeile neben zwei 44-px-Knöpfen.
33. **Fehlerseite (ErrorBoundary):** drei Knöpfe untereinander, Gap 12 px, Titel 22 px, keine Überlappung mit der Nav.
34. **Lade-Skeleton:** drei Balken je 56 px, Gap 12 px, keine Verschiebung beim Umschalten auf echte Daten (Höhe der `list-row` gegen 56 px prüfen).

**Status Schritt 5: geprüft, nicht gelaufen.** Code-Umstellung ist vollständig (Claude 6 Dateien, ChatGPT 6 Dateien). Fertig erst mit Exit 0 bei typecheck, lint, build und angesehenen Bildern bei 320 und 390 px.

### Nachtrag Fehlerbehebung (2026-12-30, Rolle ohne Shell)

```
Befund davor: FEHLER. Code-Teil vollständig, Systemlauf nicht gelaufen.
Tatsächlich ausgeführte Befehle: keine (Rolle ohne Shell). Kein src/, kein CSS geändert.
```

Was ohne Shell nachgeprüft wurde (per Grep/Lesen, nicht per Lauf):

| Vorbedingung | Stand |
|---|---|
| Umstellung in allen 6 Dateien | bestätigt: `var(--text-*)`/`var(--space-*)` an 13 Stellen, Reste nur die 3 Ausnahmen (SettingsPage 281, PlateCalculatorSheet 70, ErrorBoundary 35) |
| Tokens vorhanden | `src/styles/tokens.css:60-75`, Werte wie in der Tabelle oben |
| `npm`-Skripte vorhanden | `package.json`: typecheck `tsc --noEmit`, lint `eslint .`, build `tsc && vite build`, test `vitest run` |
| Screenshot-Skript vorhanden | `scripts/red-ui/hauptseiten.mjs` liegt im Worktree, Befehle im Kopfkommentar und in der Lauf-Anleitung (dritter Anlauf) |
| Lint-Fix aus PR #18 | `src/services/workout/setNotes.ts:10` vorhanden. *Richtigstellung 2026-12-30: Es ist die eigene Ausnahmezeile aus Commit `dec92b3d`, nicht die #18-Fassung. Siehe Eintrag «Richtigstellung setNotes.ts» unten.* |
| Vitest-Exclude `vendor/`, `sources/` | `vite.config.ts:53` vorhanden |
| Blob-Fix aus PR #18 für `photoBackupService.test.ts` | **nicht vorhanden**: `vitest.setup.ts` lädt nur `fake-indexeddb/auto`. Die Rückmeldung des Besitzers dazu ist hier gekürzt angekommen; die Lösung soll Wort für Wort aus PR #18 kommen, darum nicht geraten. Betrifft `npm test`, nicht typecheck/lint/build. |

**Ursache der Lücke:** Programmierer- und Fehlerbehebungs-Schritt hatten beide keine Befehlsausführung. Eine Prüfung aus dem Code ersetzt keinen Exit-Code und kein Bild. Der Lauf braucht den Besitzer oder einen Schritt mit Shell, Befehle unverändert aus der Lauf-Anleitung oben (dritter Anlauf, Zeilen mit Port 5173 und 4173). Danach Tabelle «Befehle» oben ausfüllen und Fälle 30–34 an den Bildern abhaken.

**Status Schritt 5 bleibt: geprüft, nicht gelaufen. RED UI: NICHT OK** (keine Bilder).

## 2026-12-30 — Richtigstellung setNotes.ts (geprüft per Lesen, Schritt 6 Vorarbeit)

**Worktree-Stand `src/services/workout/setNotes.ts` (Datei gelesen, kein Befehl):**

- Zeile 10: `// eslint-disable-next-line no-control-regex -- control characters are stripped intentionally from set notes`
- Zeile 11: `.replace(/[\u0000-\u001f\u007f]/g, " ")`
- Herkunft: eigener Commit `dec92b3d` (Schritt 3), nicht aus PR #18.
- Die #18-Fassung mit `Array.from` und `charCodeAt` ist **nicht** drin. Grep in `src/services/workout/`: `charCodeAt` 0 Treffer; `Array.from` nur in `workoutService.ts:40` und `workoutStart.atomic.test.ts:51` (andere Zwecke, nicht setNotes). In `obsidian/` kommen beide Wörter nur in diesem Eintrag vor.
- Folge: Beim Merge von #18 bleibt ein Konflikt in dieser Datei möglich. Dann gilt die Vorgabe des Besitzers (#18 Wort für Wort übernehmen).

*Nachtrag 2026-12-30 (Konfliktauflösung beim Zusammenführen mit `81e3e906`): Der Konflikt ist eingetreten und aufgelöst. Im Code steht jetzt die #18-Fassung (`Array.from` + `charCodeAt`, ≤ 31 oder 127), die eigene Ausnahmezeile mit `eslint-disable` und dem Regex ist weg (Grep in `src/services/workout/` auf `disable`, `u0000`, `replace`: 0 Treffer). Der Block «Nachtrag 2 … Übernahme aus PR #18» steht jetzt unten in dieser Datei. Lint/Tests in diesem Schritt nicht gelaufen.*

**Falsche Aussagen, die korrigiert wurden (alter Text steht, Zusatz kursiv daneben):**

- Schritt 5, Abschnitt «Grep pro Datei nach der Umstellung»: «eslint-disable-Zeile aus PR #18».
- Schritt 5, Nachtrag Fehlerbehebung, Tabellenzeile «Lint-Fix aus PR #18».

Richtig waren schon vorher: der Nachtrag «Lint-Ursache und Behebung» (Schritt 2) und der Abschnitt «Herkunft» im Eintrag «Schritt 3: Lint-Fehler `setNotes.ts`».

**Nicht gefunden:** Der im Auftrag genannte Block «Nachtrag 2» zu setNotes und die Zeile «Konfliktauflösung 2026-12-30» stehen in diesem Worktree nicht. Die beiden «Nachtrag 2»-Überschriften in dieser Datei handeln vom Skript und vom Werkzeug. Vermutung: Der Block liegt im Branch des Partners. Taucht er nach dem Merge auf, dieselbe Richtigstellung direkt darunter setzen und den alten Text stehen lassen.

**Nicht gelaufen:** `git log --oneline main..HEAD -- src/services/workout/setNotes.ts` als Beleg für die Herkunft. Code nicht angefasst.

## 2026-12-30 — Schritt 6: Hellmodus-Blitz beim Start (geprüft, nicht gelaufen)

**Ursache:** `data-theme` kam erst nach dem asynchronen Dexie-Load in `useSettings.tsx`. Bis dahin griff nur der Boot-Style in `index.html`, und der war immer dunkel.

**Lösung (ein Merker, ein Schreibort):**

- `src/hooks/useSettings.tsx`, `applyToDocument`: Nach `setAttribute("data-theme", theme)` wird der aufgelöste Wert («light» oder «dark», auch im Modus «system») per `localStorage.setItem("red-fit-theme", theme)` gemerkt, in try/catch (Safari Private Mode, gesperrter Storage). Kein zweiter Schreibort: `applyToDocument` läuft bei Load, Systemwechsel und `updateSettings`.
- `index.html`: Inline-Script **vor** dem Boot-Style liest den Merker in try/catch und setzt `data-theme` auf `<html>`, nur bei exakt «light» oder «dark». Ohne Merker bleibt alles wie bisher dunkel.
- Boot-Style: `:where(html)` bleibt `#0f1012` / `color-scheme: dark`; neu `:where(html[data-theme="light"])` mit `#f4f4f5` / `color-scheme: light` (Werte aus dem Light-Block von `tokens.css`, Zeilen 108 und 161). Boot-Text «RED Fit lädt …» bekommt im Hellmodus `#52525b` (`--text-muted` hell), sonst wäre `#a1a1aa` auf `#f4f4f5` nicht lesbar. Spezifität bleibt 0, `base.css` (`html { background: var(--bg) }`) gewinnt weiterhin.
- `theme-color`-Meta unverändert. Keine CSP im Projekt (`public/_headers` ohne, Treffer nur unter `vendor/`), das Inline-Script wird nicht blockiert.

**Datenschutz:** Der Merker enthält genau ein Wort («light» oder «dark»), keine Nutzerdaten. Er ist kein zweiter Speicherort für Einstellungen; Source of Truth bleibt Dexie.

**Bekannte Grenze:** Ändert sich das Theme über einen anderen Weg (Backup-Import, anderes Gerät), zeigt der Merker beim ersten Start noch den alten Wert, bis Dexie geladen ist. Einmaliger Blitz in die andere Richtung, danach ist der Merker aktuell.

**Messskript:** `scripts/red-ui/hauptseiten.mjs:244-249` wartet auf das gewünschte `data-theme` und bleibt kompatibel. Beim Wechsel der Variante steht kurz noch der alte Merker, das Warten deckt das ab.

**Nicht gelaufen:** `npm run typecheck && npm run lint && npm run build`; Blitz-Test Dev und Preview mit CPU 4× gedrosselt im Hellmodus, Gegenprobe mit gelöschtem Merker (muss dunkel starten); Screenshots hell/dunkel bei 320 und 390 px.

## 2026-12-30 — Schritt 6 und Abschluss Design-Runde 2: Code-Teil abgeschlossen, Systemlauf offen

```
Datum: 2026-12-30
Branch/Commit: red-loop/d9b8f3e04c, HEAD da097e50 (Git-Status beim Start; `git rev-parse` nicht gelaufen)
Ziel: Abschlussbericht der Design-Runde 2 (Schritte 3 bis 6). Kein Code angefasst.
Dateien: obsidian/08-STATUS-UND-TESTS.md (dieser Block), AUFGABEN.md (Abschluss-Eintrag)
Tatsächlich ausgeführte Befehle: keine (Rolle ohne Shell).
Offene Tests/Blocker: Systemlauf (typecheck, lint, build), Screenshots, Blitz-Test, Nav-Messung. Alles unten.
Nächster konkreter Schritt: Lauf-Anleitung unten ausführen, Tabellen hier nachtragen, dann Runde 3 planen.
```

**Warum «Code-Teil abgeschlossen» und nicht «abgeschlossen»:** Kein Befehl ist in dieser Runde gelaufen. Jeder Schritt von 3 bis 6 hatte eine Rolle ohne Shell. Eine Überschrift «abgeschlossen» würde dem Inhalt widersprechen. Der Code-Teil ist vollständig, der Nachweis fehlt.

### Was in der Runde 2 drin ist (Commits im Worktree, per Git-Status beim Start)

| Schritt | Inhalt | Commit | Nachweis |
|---|---|---|---|
| 3 | Lint-Ausnahmezeile `setNotes.ts:10`, Nav-Druck bei «weniger Bewegung», konzentrische Radien | `dec92b3d` u. a. | gelesen |
| 4 | Schriftgrössen der fünf Hauptseiten auf Tokens, FAB-Padding 96 px, Messskripte (`hauptseiten.mjs`, `nav-pruefung.mjs`) | mehrere, siehe Schritt-4-Einträge | gelesen |
| 5 | SettingsPage-Nachzug, Workout-Komponenten und sechs Training-Dateien auf Tokens | `e4eca987`, `3ec044d8` | gelesen |
| 6a | Obsidian-Eintrag `setNotes.ts` an den Code angepasst (Regex mit Ausnahmezeile, nicht #18-Fassung) | `f9ff6f04` | gelesen |
| 6b | Ernährungs-Fluss auf Tokens (ChatGPT, acht Dateien) | `870c7abd` | Grep unten: 0 feste Werte unter `src/features/nutrition/` |
| 6c | Onboarding, Backup, Body-/Coach-Komponenten auf Tokens (Claude) | `39a2bc7e` | Grep unten: `BackupPage.tsx` 0, Rest nur Ausnahmen |
| 6d | Hellmodus-Blitz beim Start: Merker `red-fit-theme` in localStorage, Inline-Script in `index.html` vor dem Boot-Style | `da097e50` | `index.html:23-28`, `useSettings.tsx:25` gelesen |

Für 6b und 6c gibt es in dieser Datei keinen eigenen Eintrag (Grep nach den Commit-Hashes und «Ernährungs-Fluss»: 0 Treffer). Der Nachweis ist nur der Grep unten.

### Befehle

| Befehl | Exit-Code | Fehler | Warnungen | Grössen | Stand |
|---|---|---|---|---|---|
| `npm run typecheck` | – | – | – | – | geprüft, nicht gelaufen. Erwartung grün: nur String-Werte in `style`-Objekten, `CSSProperties` erlaubt `string` |
| `npm run lint` | – | – | – | – | geprüft, nicht gelaufen. Erwartung grün: Ausnahmezeile `setNotes.ts:10` steht; `.mjs`-Skripte fallen nicht unter lint |
| `npm run build` | – | – | – | Initial-JS / CSS / Three-Chunk: nicht gemessen | geprüft, nicht gelaufen |
| `npm test` | – | – | – | – | geprüft, nicht gelaufen. Erwartung: 6 rot in `photoBackupService.test.ts` (Blob-Fix aus PR #18 fehlt weiterhin, `vitest.setup.ts` lädt nur `fake-indexeddb/auto`) |

Letzte echte Messung bleibt die des Besitzers auf `main 0154d7b5` (typecheck grün, lint rot, test 256/262, build grün). Aus diesem Branch gibt es keine Zahl.

**Zum Nachtragen (Shell im Projektordner):**

```
npm run typecheck ; echo EXIT $LASTEXITCODE
npm run lint      ; echo EXIT $LASTEXITCODE
npm run build     ; echo EXIT $LASTEXITCODE      # Grössen aus der Vite-Tabelle: index-*.js, index-*.css, three-/coach-Chunk
```

### Screenshots hell/dunkel, 320 und 390 px

Ordner `.red-loop-anhang/` enthält **kein einziges PNG** (Glob `**/*.png`: 0 Treffer). Die Pfade unten sind **Sollpfade**, kein Bild existiert. `fahren.mjs` benennt Bilder `<variante>-<Breite>x<Höhe>.png` im `--aus`-Ordner.

```
npm run dev                                             # Fenster 1, Port 5173 (Demo-Daten)
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/ --aus .red-loop-anhang/schluss --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x640@2,390x844@2
npm run preview                                         # Fenster 2, Port 4173 (leer)
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/ --aus .red-loop-anhang/schluss-leer --projekt . --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x640@2,390x844@2
```

| Soll-Pfad (Muster) | Was | Stand |
|---|---|---|
| `.red-loop-anhang/schluss/heute-hell-oben-320x640.png` | Heute hell, oben, 320 px | fehlt |
| `.red-loop-anhang/schluss/heute-dunkel-unten-390x844.png` | Heute dunkel, unten (über Nav und FAB), 390 px | fehlt |
| `.red-loop-anhang/schluss/{training,ernaehrung,fortschritt,mehr,einstellungen}-{hell,dunkel}-{oben,unten}-{320x640,390x844}.png` | übrige Hauptseiten, 48 Bilder | fehlen |
| `.red-loop-anhang/schluss/ernaehrung-datum-{hell,dunkel}-{320x640,390x844}.png` | Datum «Donnerstag, 31. Dezember» | fehlen |
| `.red-loop-anhang/schluss/hauptseiten-messung.json` | 52 Messzeilen (Rollbalken, Luft zur Nav, FAB, Datum, Nav-Labels) | fehlt |
| `.red-loop-anhang/schluss-leer/…` | dasselbe am Preview mit leerer Datenbank | fehlen |

Hinweis zur Fensterhöhe: Die Schritt-4-Anleitung nutzte `320x568@2,390x844@3`, der Schritt-4-Schriftgrössen-Eintrag `320x640@2,390x844@2`. Für den Abschluss gilt die zweite Zeile (Vorgabe des Auftrags); beide zeigen dieselbe Breite, nur das untere Bild unterscheidet sich.

### Blitz-Test (Hellmodus-Start)

**Ergebnis: nicht gelaufen.** Vorgehen für den Lauf, Ergebnis danach hier eintragen:

1. Dev-Server (Port 5173) und Preview (Port 4173), je einmal.
2. DevTools → Performance → CPU 4× gedrosselt, Netzwerk «Fast 3G».
3. Einstellungen → Theme «Hell», Seite neu laden: erster gemalter Frame muss `#f4f4f5` sein (Performance-Aufnahme mit Screenshots, oder Film mit dem Handy). Erwartet: kein dunkler Frame.
4. Theme «System» bei hellem Systemschema: wie 3.
5. Gegenprobe: `localStorage.removeItem("red-fit-theme")`, neu laden im Hellmodus: **ein** dunkler Frame ist erwartet (Merker fehlt, Dexie noch nicht da), danach hell. Das ist die bekannte Grenze aus dem Schritt-6-Eintrag.
6. Dunkelmodus mit Merker «dark»: kein heller Frame.

Aus dem Code geprüft (gelesen, nicht gemessen): Script steht vor dem Boot-Style (`index.html:23` vor `:33`), prüft exakt «light»/«dark», try/catch um localStorage; `:where()` hält Spezifität 0. Keine CSP im Projekt, das Inline-Script wird nicht blockiert.

### Nav-Messung

**Nav-Label bleibt 10.5px ohne Entscheid.** `mobile.css:101` 10.5 px, unter 360 px Breite `mobile.css:173` 10 px. `tools/nav-pruefung.mjs` existiert, `nav-messung.json` nicht. Lauf:

```
node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today --aus .red-loop-anhang/nav-bilder --projekt . --vorher tools/nav-pruefung.mjs --fenster 320x640@2,390x844@2
```

Entscheidvorlage nach dem Lauf: Passt «Ernährung» bei 320 px in 12 px (`passt12px: true`), Label auf `--text-xs` setzen und die 360-px-Stufe streichen. Passt es nicht, Label auf 11 px mit `letter-spacing: -0.01em` oder Icon-only unter 360 px mit `aria-label`. Beides erst nach Zahl.

### Bewusst gelassene feste Werte (Stand HEAD da097e50, Grep `(fontSize|gap|padding\w*|margin\w*):\s*\d` in `src/**/*.tsx` plus `fontSize={n}`)

Zählung: 53 Zeilen in 17 Dateien mit dem Style-Grep, davon **20 Zeilen nur Nullwerte** (`margin: 0`, `padding: 0`, brauchen kein Token), **33 Zeilen mit echtem Wert in 12 Dateien**; dazu **9 SVG-Attribute in 4 Dateien**. Zusammen 62 Treffer in 19 Dateien, deckungsgleich mit der Planungszählung. Ernährungs-Fluss (`src/features/nutrition/**`, 7 Dateien) und `BackupPage.tsx`: **0 Treffer**.

| Datei | Zeile | Wert | Grund, in Schritt 3 bis 6 gelassen |
|---|---|---|---|
| `src/features/more/AboutPage.tsx` | 10 | `padding: "24px 0 10px"` | Nebenpfad (Mehr → Über), nicht im Kernweg |
| | 11 | `fontSize: 34` | Nebenpfad, Markenzahl weit über `--text-2xl` (26) |
| | 14 | `marginTop: 6` | Nebenpfad |
| | 17 | `fontSize: 13`, `marginTop: 8` | Nebenpfad |
| | 25, 27, 28 | `fontSize: 15`, `lineHeight: 1.9`, `paddingLeft: 4` | Nebenpfad |
| | 39 | `marginTop: 14` | Nebenpfad |
| | 40 | `fontSize: 16`, `marginBottom: 10` | Nebenpfad |
| | 43, 45, 46 | `fontSize: 15`, `lineHeight: 1.9`, `paddingLeft: 20` | Nebenpfad |
| `src/features/more/PrivacyPage.tsx` | 5, 7 | `fontSize: 15`, `lineHeight: 1.6` | Nebenpfad |
| | 14 | `gap: 14` | Nebenpfad |
| | 16, 24, 32 | `fontSize: 17`, `marginBottom: 8` (3×) | Nebenpfad |
| | 40 | `fontSize: 14` | Nebenpfad |
| `src/features/more/DiagnosticsPage.tsx` | 93, 94, 95 | `gap: 12`, `padding: "8px 0"`, `fontSize: 15` | Nebenpfad |
| | 150 | `fontSize: 13`, `marginTop: 14` | Nebenpfad |
| `src/features/more/ThreeDDemoPage.tsx` | 52 | `marginTop: 14` (dazu `height: 340`, `padding: 0`) | Nebenpfad, 3D-Demo |
| | 58 | `padding: 18` | Nebenpfad |
| | 64 | `marginTop: 14` | Nebenpfad |
| | 75 | `fontSize: 14`, `marginTop: 16` | Nebenpfad |
| `src/features/progress/ProgressPage.tsx` | 104, 114, 137, 144 | `fontSize={12}` | SVG-Attribut, `var()` wirkt dort nicht sicher; Charts getrennt behandeln |
| `src/components/progress/ExerciseWeightChart.tsx` | 113, 116 | `fontSize={11}` | SVG-Attribut, Chart |
| | 124, 126 | `fontSize: 12`, `marginTop: 2` | Chart-Legende, mit dem Chart zusammen umstellen |
| `src/components/progress/TrainingHeatmap.tsx` | 76 | `fontSize={10}` | SVG-Attribut, Chart; unter 13 px, mit Charts entscheiden |
| | 105 | `fontSize: 13`, `marginTop: 8` | Chart-Legende |
| `src/components/exercise/MuscleMap.tsx` | 363, 373 | `fontSize={11}` | SVG-Attribut, Zeichnung |
| `src/features/training/workout/WorkoutPage.tsx` | 571 | `paddingBottom: 96` | Vollbild-Workout, gleicher Wert wie Content-Padding, weit neben dem Raster |
| | 650 | `fontSize: 44` | Timer-Zahl, weit über `--text-2xl` |
| | 678 | `fontSize: 24` | Seitentitel, je 2 px neben xl (22) und 2xl (26); Entscheid offen |
| `src/features/settings/SettingsPage.tsx` | 281 | `marginTop: 30` | Abstand vor «Alle lokalen Daten löschen», 6 px neben space-6; Besitzer-Entscheid (24 oder neues `--space-8`) |
| `src/components/workout/PlateCalculatorSheet.tsx` | 70 | `gap: 3` | Scheibengrafik, Zeichnung in px |
| `src/components/feedback/ErrorBoundary.tsx` | 35 | `paddingTop: 80` | Fehlerseite, weit neben dem Raster |
| `src/features/onboarding/OnboardingPage.tsx` | 282 | `padding: "28px 0"` | Hero-Bereich, 4 px neben space-6 |
| | 303, 306 | `fontSize: 52`, `lineHeight: 1.1` | Hero-Zahl, weit über dem Raster |
| `src/components/body/ReadinessSection.tsx` | 43, 45 | `fontSize: 34`, `lineHeight: 1.1` | Readiness-Zahl, weit über `--text-2xl` |

Nur Nullwerte (kein Token nötig, bleiben): `CoachPage.tsx` 140/141/163, `PhotosPage.tsx` 55/96, `ExerciseDetailPage.tsx` 380/441/442/468/469/498/499, `BodyHomePage.tsx` 71, `CoachInsightsCard.tsx` 80, `WorkoutPage.tsx` 678/826/951/961/974, `OnboardingPage.tsx` 415, `ReadinessSection.tsx` 81, `ThreeDDemoPage.tsx` 52.

Nicht Teil der Runde (keine Token-Vorgabe): `borderRadius` mit festen Zahlen in `OnboardingPage.tsx` 121/293, `SettingsPage.tsx` 55, `WorkoutPage.tsx` 746, `TrainingPage.tsx` 70 (999), `PhotosPage.tsx` 51/75/100, `PlateCalculatorSheet.tsx` 79/89/98, `ExerciseDetailPage.tsx` 150/355/408/420, `ExerciseCoach3D.tsx` 335. Für Runde 3 vormerken, falls Radius-Tokens gewünscht sind.

### RED UI

**RED UI: NICHT OK** (keine eigenen Bilder, kein Befehl gelaufen; alles unten ist aus dem Code abgeleitet, nicht gesehen)

| Ort | Fehler | Schwere | Lösung |
|---|---|---|---|
| Alle Seiten, Dunkelmodus: `.btn--primary`, FAB, Onboarding-Knopf | Weiss auf `--accent-2` `#f97316` (`tokens.css:21`) am Verlaufsende nur ≈ 2,8 : 1 (gerechnet) | stört | Besitzer-Entscheid: `#ea580c` oder `#c2410c` auch dunkel, oder Text auf `#0f1012` statt Weiss. Färbt das Produkt um, darum offen |
| Bottom Nav, 320 px | Label 10 px, unter 13 px, «Ernährung» knapp (Vorhersage) | stört | Nav-Messung laufen lassen, dann Entscheid wie oben |
| Hellmodus, Start | Dunkler Blitz: **behoben in Code** (`da097e50`), nicht gemessen | klein | Blitz-Test oben |
| Hellmodus, Start, Browser-Chrome | `theme-color` Meta fest `#0f1012` (`index.html:9`); Adressleiste bleibt dunkel über heller App | klein | Meta je Theme setzen (Inline-Script oder `useSettings`), Runde 3 |
| Training, 390 px | Name des aktiven Plans 19 → 17 px (`--text-lg`), einzige Stelle, die kleiner wurde | klein | Im Bild neben Heute (22 px) ansehen; wirkt er schwach, `--text-xl` |
| Heute/Ernährung, 320 px | Quick-Action-Label 13 px: «Mahlzeit» ≈ 51 px in 57 px Platz (Rechnung), zweizeilig möglich bei grösserer Systemschrift | klein | Bild bei 320 px hell/dunkel; bricht es um, Kurzform oder Icon grösser |
| Ernährung, 320 px | «Donnerstag, 31. Dezember» zwischen den Pfeilen vermutlich zwei Zeilen (Vorhersage ≈ 210 px in ≈ 172 px) | stört | Bild `ernaehrung-datum-*-320x640.png`; wenn bestätigt → Kurzform «Do., 31. Dez.» unter 360 px |
| Alle Hauptseiten, Position unten | FAB über letztem Knopf: **behoben in Code** (`mobile.css` + 96 px), nicht gesehen | stört | Bild «unten» je Seite, `fab.letzterInhaltVerdeckt` muss `false` sein |

Gut gelöst (aus dem Code, nicht am Bild): ein Schreibort für den Theme-Merker; Tokens durchgängig in Kernweg Heute/Training/Ernährung/Fortschritt/Mehr/Einstellungen/Workout/Backup/Onboarding; `--text-soft` angehoben auf ≈ 5,1 : 1 dunkel, ≈ 5,7 : 1 hell (gerechnet).

Nicht geprüft: jedes Bild, jeder Kontrast am Pixel, Tastatur-Fokus, Bildschirmtastatur, kompakte Nav, Dock-Zustände, 200 % Zoom, iPhone echt.

### Agent Tester: Fälle (Nummern laufen weiter, alle offen)

35. **Blitz hell, Dev und Preview, CPU 4×:** Theme «Hell» gesetzt, neu laden. Erster Frame `#f4f4f5`? Boot-Text «RED Fit lädt …» in `#52525b` lesbar?
36. **Blitz dunkel:** Theme «Dunkel», neu laden. Kein heller Frame, Boot-Text `#a1a1aa` auf `#0f1012`.
37. **Merker gelöscht:** `localStorage.removeItem("red-fit-theme")`, Hellmodus in Dexie. Erwartet genau ein dunkler Frame, danach hell, Merker danach wieder «light».
38. **Theme «System», Systemschema wechseln bei offener App:** `data-theme` und Merker folgen sofort (`applyToDocument` an `matchMedia`-Listener). Neu laden, kein Blitz in die alte Richtung.
39. **Backup-Import mit anderem Theme:** Nach Import und Neuladen ein Blitz in die alte Richtung erlaubt (bekannte Grenze), beim zweiten Laden nicht mehr.
40. **Safari Private Mode / Storage gesperrt:** Kein Fehler in der Konsole, App startet dunkel, Einstellungen funktionieren trotzdem.
41. **Ernährungs-Fluss 320 px hell und dunkel:** FoodList, FoodForm, AddMeal, MealPlan, Scan, EnergyGoalCalculator: keine Zeile bricht ungewollt, Eingaben 16 px, keine feste Zahl mehr sichtbar anders als vorher (Vergleich mit `main`-Preview).
42. **Onboarding-Knopf Kontrast:** Primärknopf hell (`#c2410c`, ≈ 5,2 : 1) und dunkel (`#f97316`, ≈ 2,8 : 1) am Pixel messen. Dunkel wird rot erwartet.
43. **Backup-Vorschau lang:** Import mit 3000 Einträgen, Vorschau-Liste: Tokens-Abstände, Knöpfe «Zusammenführen»/«Abbrechen» bleiben über der Nav erreichbar, kein FAB darüber.
44. **Hero-Zahlen:** Onboarding `fontSize: 52` und Readiness `34` bei 320 px: Zahl bleibt einzeilig, keine Abschneidung.
45. **Nebenpfade unverändert:** About, Privacy, Diagnostics, 3D-Demo sehen aus wie auf `main` (bewusst nicht umgestellt), aber Nav und Tokens-Farben greifen auch dort.

### Offene Punkte für Runde 3

- **Grün/Liquid-Glass-Dock** aus dem Konzept: erst in V2. Akzent bleibt Rot, Dock bleibt wie in Schritt 5 angenommen.
- **`theme-color`-Meta** je Theme (`index.html:9` fest `#0f1012`). Im Inline-Script zusammen mit `data-theme` setzen und in `applyToDocument` nachführen.
- **Charts auf Tokens:** SVG-Attribute `fontSize={10|11|12}` in `ProgressPage`, `ExerciseWeightChart`, `TrainingHeatmap`, `MuscleMap` getrennt behandeln (Wrapper-`<g style>` oder CSS-Klasse mit `font-size: var(--text-xs)`); Legenden-Texte daneben im selben Schritt. Heatmap 10 px liegt unter 13 px.
- **`--text-xs` 12 px** unter der 13-px-Grenze: auf 13 px heben oder entfernen; nach dem Nav-Entscheid.
- **Nav-Label-Messung** und Entscheid 10.5 px / 10 px.
- **Nebenpfade** About, Privacy, Diagnostics, 3D-Demo auf Tokens (31 Werte, Tabelle oben).
- **Ausnahmen entscheiden:** `marginTop: 30` (24 oder `--space-8`), `fontSize: 24` Workout-Titel (xl oder 2xl), `padding: "28px 0"` Onboarding.
- **Dunkelmodus Weiss auf `#f97316`:** Besitzer-Entscheid, färbt das Produkt um.
- **setNotes.ts** beim Merge von #18 Wort für Wort auf die #18-Fassung (`Array.from`/`charCodeAt`), eigene Ausnahmezeile fällt dann weg.
- **Blob-Fix** für `photoBackupService.test.ts` aus #18 (`vitest.setup.ts`, `vite.config.ts`, Testdatei) Wort für Wort übernehmen, nicht nachbauen.
- **Radius-Tokens** (optional, Liste oben), **`--media-scrim`** für Foto-Schleier (`PhotosPage.tsx:75`, `ExerciseDetailPage.tsx:355`).
- **Systemlauf und Bilder** dieser Runde zuerst. Ohne Exit-Codes und angesehene Bilder startet Runde 3 nicht.

**Status Design-Runde 2: Code-Teil abgeschlossen, Systemlauf offen. RED UI: NICHT OK** (keine Bilder).

### Nachtrag 2 (gleicher Tag) — Messung des Besitzers und Übernahme aus PR #18

- **Gemessen (Claude Code auf Windows im Auftrag des Besitzers, `main` 0154d7b5, mit dem `vendor/`-Exclude in `vite.config.ts`):**

  | Befehl | Ergebnis vorher |
  |---|---|
  | `npm run typecheck` | grün |
  | `npm run lint` | rot, 1 Fehler (`src/services/workout/setNotes.ts`, Steuerzeichen im Regex) |
  | `npm run test` | 256 grün, 6 rot, alle in `src/services/backup/photoBackupService.test.ts` («asset.blob.arrayBuffer is not a function») |
  | `npm run build` | grün |

- **Ursache der Testfehler:** happy-dom liefert ein `Blob` ohne `arrayBuffer()`/`text()`. Browser und WKWebView haben die Methoden; der Produktionscode ist korrekt. Der Fehler liegt nur in der Testumgebung.
- **Behoben durch Übernahme aus PR #18 (`feat/red-id-home-web`), Wort für Wort, damit später kein Konflikt mit #18 entsteht.** Dort sind lint und 262 von 262 Tests grün. Die RED-ID-Teile der PR wurden **nicht** übernommen. Drei Dateien:
  1. `src/services/workout/setNotes.ts`: Steuerzeichen werden über `Array.from` + `charCodeAt` (≤ 31 oder 127) ersetzt statt über den Regex mit `\u0000-\u001f\u007f`. Gleiches Verhalten, behebt den Lint-Fehler.
  2. `src/services/backup/photoBackupService.test.ts`: Node-`Blob` aus `node:buffer` wird in dieser Suite per `vi.stubGlobal` eingesetzt (`beforeAll`), danach `vi.unstubAllGlobals()` (`afterAll`).
  3. `vitest.setup.ts`: Polyfill für `Blob.prototype.arrayBuffer`/`text` über `FileReader`, nur wenn die Methode fehlt. Gilt nur im Testlauf, nie im Bundle.
- **Endlauf nach der Übernahme: nicht gemessen.** Dieser Schritt hatte keine Befehlsausführung. Erwartung aufgrund der #18-Messung: lint 0 Fehler, Tests 262/262, typecheck und build unverändert grün. Solange das nicht gelaufen ist, gilt die Root-PWA **nicht** als grün.
- **Annahme, nicht geprüft:** `import { Blob } from "node:buffer"` im Test braucht `@types/node` im TS-Programm. `tsconfig.json` setzt `types` auf `vite/client` und `vite-plugin-pwa/client`; die Node-Typen kommen über die Vite-Typen (`vite.config.ts` ist im `include`) mit. In #18 war typecheck mit genau diesem Import grün.
- **Tabu eingehalten:** `src/components/layout/BottomNav.tsx`, `src/styles/tokens.css`, `src/services/storage/database.ts`, `package.json`, `package-lock.json` unverändert; keine neue Dependency; keine Migration, kein Store.
- **Übergabe an Teil 5:** Im Projektordner `npm ci`, dann `npm run typecheck && npm run lint && npm run test && npm run build`. Zahlen hier eintragen (erwartet: Test Files 36, Tests 262, lint 0). Nichts mergen, nichts pushen, nichts kommentieren.

## 2026-11-10 — Agent 04: iPhone-IPA erfolgreich gebaut und direkt geprüft

- **Aktiver Produktpfad:** Original-openGym als RED Fit unter `vendor/opengym-upstream/frontend/`, **keine** neue Legacy-Root-PWA als iPhone-App. Branch `agent/redfit-04-ios-android`, bestehende Draft-PR #13 gegen `main`.
- **Belegt:** macOS/Xcode-GitHub-Run [42718097186](https://github.com/Redurbabat/Red-Fit/actions/runs/42718097186) ist **vollständig erfolgreich**, inkl. iOS-Simulator, iPhone-arm64-Device, Swift-Assetgenerator, aller eingebetteten originalen Watch-/Widget-/Background-Asset-Ziele und IPA-Paketvalidator. Root-CI [42718096994](https://github.com/Redurbabat/Red-Fit/actions/runs/42718096994) **erfolgreich**.
- **Echtes heruntergeladenes IPA geprüft:** GitHub-Artifact [13718993845](https://github.com/Redurbabat/Red-Fit/actions/runs/42718097186/artifacts/13718993845); `RED-Fit-UNSIGNED.ipa` **217875794 Bytes**, SHA-256 `95e46cb065a0d9bae5e01d593732f5aa42c002351979656a750dd7ba4cff963c`. 13668 ZIP-Einträge, CRC vollständig bestanden, alle fünf nativen Apple-`Info.plist`-Bundles konsistent, iPhone/Watch/Widgets = `RED Fit`; Asset-Downloader = `RED Fit animations`. Für Details siehe `docs/agent-runs/04-iphone-first.md`.
- **Offen:** Apple-Signierung und Provisioning aller 5 Targets, noch Upstream-IDs `ch.opengym.app*` und App Group `group.ch.opengym.app`; keine Behauptung einer Installation am iPhone, von funktionierender HealthKit-/Background-/Watch-Nutzung oder von Offline-/Sperr-/Wiederaufnahme-Abnahme. Eigentümerentscheidung zur eigenen Bundle-ID/Team-Signing und reale Gerätetests nötig. **Nicht** unüberlegt umbenennen oder App Group/Keychain-Datenzugriff zerstören. Keine Geheimnisse teilen.

## 10.11.2026 — Agent 05 integration QA follow-up

- PR [#17](https://github.com/Redurbabat/Red-Fit/pull/17) is the single integration draft on integration/red-fit-opengym-iphone-20261110. All five source PR heads are included; no merge into main.
- Original frontend workflows failed due to Vitest collecting three node:test-only iOS guard suites. Changed frontend/vite.config.js on integration branch in commit ffe2902e8a24cc348601af60d960de8edb5728d0; actual rerun pending.
- Extra failures: Tour.test.jsx:513 once in nutrition full suite and OpenGymUITests.swift:67 in original iOS onboarding/Home smoke. Both remain open.
- Root CI and combined iOS simulator workflow were green at old integration head 9740f4bc, not confirmation of real iPhone install. Github repository visibility is public.
- Next: confirm new CI head, then fix iOS native navigation/onboarding failure; no signed IPA or secrets release.

## 2026-11-10 — PR #17: neues RED-Fit-Branding und Dock-Integration

- Weiterarbeit direkt auf `integration/red-fit-opengym-iphone-20261110`, ausgehend von `a7be58b`. Alle fünf aktuellen Quell-PR-Heads (#11–#15) sind mit Git als Vorfahren bestätigt.
- Letzte Nutzerentscheidung fürs Logo: **Bordeaux/Elfenbein, abstraktes eigenständiges Symbol aus drei fließenden Formen; kein R, keine Buchstaben und keine Hantel**. Nur dieser letzte Entwurf ist eingebaut.
- Neue primäre und alternative App-Icons, Splash für iPhone/Watch/Android, PWA/Referenz-Icons, Onboarding, Druck-/Share-Marke; sichtbare Texte aller unterstützten Sprachen und neue Exportnamen = RED Fit. Update-/Projektlinks zeigen ins eigene Repo. Alte Daten-/URL-/Importkennungen und originale Lizenzhinweise bleiben kompatibel.
- Echtes UIKit-`UITabBar` bleibt erhalten; Web-Fallback schwebend und >=44px. Ernährung markiert Home. Native Leiste versteckt sich auch hinter der ersten Einführungstour. Health-Origin-Erkennung umfasst neue und alte Bundle-IDs.
- Browser-A11y belegt `Today Rest day` als Button: XCUITest nutzt nun den echten Button statt nicht vorhandenem separatem `Today`-Text, schließt die optionale Tour vor Dock-Taps und hängt bei Fehlschlag Screenshots/A11y an.
- Tatsächlich bestanden: **218 Offline-Regressionen**, **23 native Struktur-/Identitäts-/Bundle-Guards**, **89 fokussierte Branding-/Backup-/Health-/Dock-Tests**, **28 zusätzliche Exporttests**, Original-Web-/Mobile-Build und Safari-15.5-Syntaxcheck. Chromium: vier Breiten, Navigation, 80 g = 296 kcal, Reload-Persistenz, Offline-Navigation, Reduce Motion, keine JS-Ausnahmen.
- Root vollständig: **268/268 Tests**, Typecheck, Lint und Build bestanden. Original-Frontend-Gesamtlauf: **7.983 bestanden, 1 veraltete FIT-Dateinamensassertion fehlgeschlagen**. Diese erwartete noch `opengym-…fit`, obwohl der Export korrekt `red-fit-…fit` erzeugt. Assertion aktualisiert; anschließender Lauf der gesamten betroffenen Workout-Detail-/FIT-Suites: **36/36 bestanden**, ohne weitere Produktcodeänderung. Kein einzelner vollständig grüner Gesamtlauf nach dieser reinen Testkorrektur behauptet.
- Zusätzlich **45/45** Nachtests der Backup-/Settings-/Routing-Korrekturen und **9/9** QA-Harness-Tests bestanden. GitHub-QA erkannte den legitim umbenannten Package-Namen zuvor nicht; der Guard erlaubt jetzt ausdrücklich das originale und das umbenannte Frontend, lehnt die Root-PWA weiterhin ab.
- macOS-Run [42851915523](https://github.com/Redurbabat/Red-Fit/actions/runs/42851915523), Produktionsstand `b3d58a99`: **Simulator-Build, unsignierter Gerätebuild und tatsächliche IPA-Integritätsprüfung bestanden**. Der anschließende XCUITest wurde durch den neueren Branch-Stand abgelöst/abgebrochen, nicht als erfolgreich gewertet. Folgende Änderungen betreffen nur QA-Harness, Test-Erwartung und Dokumentation; nativer/Frontend-Produktcode ist unverändert. Neuester PR-Workflow bleibt maßgeblich für die UI-Abnahme.
- Offen: macOS-Xcode-Workflow für diesen neuen Stand, echte iPhone-/Watch-Darstellung und native Minimierung, Signing/installierbare IPA, Android-/Windows-Binaries. Kein Merge, keine Veröffentlichung/kein manueller Deploy.
- Details: `docs/design/RED-FIT-BRAND-INTEGRATION.md`, `docs/agent-runs/00-consolidated-integration.md`; reproduzierbarer Browsercheck: `E2E_BASE_URL=http://localhost:4173 node tools/redfit-original-e2e.mjs` gegen einen lokalen `VITE_MOBILE=1`-Preview.

## 2026-11-10 — PR #17: iPhone-Priorität und lokale Daten ohne Drittanbieter

- Alle aktuellen Heads von PR #11–#15 erneut über GitHub gelesen und als Vorfahren von PR #17 bestätigt. Integration bleibt in der Original-App. Neuer repo-lokaler Skill `skills/red-fit-ios/SKILL.md` adaptiert relevante RED-Morph-/RED-Bit-Regeln mit Quellen; keine Audio-Subsysteme oder behaupteten proprietären Xcode-Skill-Exporte.
- Fester lokaler App-Start vor Store-/Routenimport: kein Server-/KI-Login, Tracking, externe Karten, Health-Weitergabe oder systemische Sprachausgabe. Fetch/XHR/Beacons/Sockets und native HTTP prüfen die lokale Policy; CSP blockiert externe Ressourcen. Alte Server-/Konto-Dateien bleiben erhalten und werden nur zur lokalen Zuordnung früherer Ernährungsdaten gelesen.
- Native Hintergrund-Serverabfragen, MapKit-Suche und externe Asset-Downloads gesperrt; Apple-Asset-Autodownloads deaktiviert, altes `opengym.ch`-Associated-Domain-Entitlement entfernt. Documents/Library werden auf iOS vom Systembackup ausgeschlossen; konkreter Geräte-/iCloud-Nachweis bleibt offen. Manuelle Exporte bleiben explizite Nutzeraktionen.
- Echtes UIKit-TabBar mit einer WKWebView erhalten; stabile Tab-Accessibility-IDs ergänzt. Optionalen Tour-Dialog vor der Home-Suche im XCUITest schließen. Historischer Simulatorvergleich mit zwei fest eingefrorenen Agenten-Commits nur noch manuell; aktuelle Abnahme über `red-fit-iphone.yml`.
- **Bestanden auf finalem lokalen Produktstand:** 114/114 fokussierte Vitest-Tests (12 Dateien), mobiler Original-App-Vite-Build, Safari-15.5-Syntax, 23 native Quell-/Identitäts-/Bundle-Guards, 14 QA-Harness-/Baseline-Tests, 10 Progressions-/Herkunftsprüfungen, Root-Typecheck und Root-Lint. Skill-Frontmatter mit vorhandenem JS-YAML-Parser geprüft; Python-Validator mangels PyYAML nicht ausgeführt.
- Echter isolierter Chrome-Lauf mit synthetischen Daten: vier Dockziele, 80 g = 296 kcal, Reload-Persistenz, Offline-Navigation und vier abgewiesene Übertragungswege; **0 externe Requests, 0 Server-API-Requests**. Kein nativer Traffic-Mitschnitt behauptet.
- Lokaler Original-Gesamtlauf auf währenddessen bearbeitetem Windows-Stand: 7.981 bestanden, 23 fehlgeschlagen; enthält POSIX-/Pfad-/CRLF-Annahmen und zwei inzwischen im fokussierten Nachlauf korrigierte Startprüfungen. **Kein komplett grüner finaler Gesamtlauf behauptet.** Maßgeblich wird der saubere Linux-CI-Lauf des gepushten Commits.
- Nutzer fordert anschließend ausdrücklich sofortigen Push und sofortigen iOS-/IPA-Start. macOS-Workflow wird auf dem Integrationsbranch gestartet/geprüft. Build-/XCUITest-Ergebnis, Apple-Signing und tatsächliche Geräteinstallation getrennt nachweisen. Keine Veröffentlichung oder Merge nach main.
- Details und Grenzen: `docs/LOCAL-ONLY-IOS.md`. Browsercheck: `node tools/opengym-qa/local-only-browser.mjs` gegen das vorher gebaute Original-`dist/`.

## 2026-11-11 — Originale Apple-Glasleiste als nativer Fenster-Container

- Nutzer bestätigt: alte Leiste in der **installierten IPA**, iOS **26.6.1**. Letzten Lauf `42877430917` geprüft: Simulator-/Gerätebuild und IPA-Integrität bestanden; echter XCUITest scheiterte mit **native iPhone system tab bar is missing**. Ein Git-Push allein aktualisiert keine bereits installierte IPA.
- Ursache in der Einbindung: `CAPBridgeViewController.view` ist die WKWebView; die bisher separat hinzugefügte `UITabBar` lag innerhalb dieser WebView. Jetzt besitzt das iPhone-Fenster einen vollständigen `REDFitNativeTabController: UITabBarController`. Fünf native Hosts verwenden denselben ursprünglichen Bridge-Controller und dieselbe WKWebView; Trainings-/Ernährungslogik bleibt im bestehenden React-Store.
- Standard-UIKit-Glas, Form, Auswahl und Layout ohne selbst gezeichnetes Glas. System-Minimierung `.onScrollDown` konfiguriert und die echte WK-Scrollview explizit angebunden. Keine erfolgreiche visuelle Minimierungsabnahme vor Simulatorbefund behauptet.
- Neuer nativer Readiness-Handshake: Web-Dock wird erst nach Bestätigung des tatsächlichen Root-Containers verborgen, einschließlich Accessibility. Gemessener nativer Überlappungsbereich ersetzt die pauschalen 120px-Zuschläge. Tastatur-/Modal-/Workout-Ausblendung und Original-Routen bleiben gekoppelt.
- **Lokal bestanden:** 61/61 Dock-/Routen-/Styles-/Handshake-Vitest-Tests, 24 native Quell-/Identitäts-/Bundle-Guards, mobiler Original-App-Build und echter Chrome-Privacy-/Nutrition-/Offline-Lauf (0 externe/Server-API-Requests). Zusätzlich 52 fokussierte Datenschutz-/Store-/Routingtests während der Umsetzung bestanden. Workflow-YAML geprüft.
- iPhone-CI ergänzt Build-Commit im sichtbaren App-Versionsstring, brauchbare Accessibility-Diagnose und einen exportierbaren Ausschnitt der nativen Leiste auf leerem synthetischem Home. Keine IPA, keine separat lizenzierten Übungsbilder und keine echten Nutzerakten öffentlich hochladen. Vollständige private Build-Artefakte bleiben an privates Repo gebunden.
- Aktueller Agent-02-Test nutzt den integrierten Handshake statt eines eingefrorenen alten Branch-Tests. Neue native macOS-Abnahme auf dem nächsten gepushten Commit starten und Ergebnis prüfen. Apple-Signing/reale Installation weiter getrennt nachweisen.

### Externer Build-Blocker nach Push

- Commit `c2df7900` auf PR #17 gepusht und Lauf `42996454883` gestartet. GitHub verweigert den Start des Mac-Jobs nach 2 Sekunden, ohne Build-Schritte: **The job was not started because an Actions budget is preventing further use.** Kein neuer nativer Kompilier-/IPA-/UI-Erfolg behauptet; keine Kontolimits verändert und keine unveränderten Wiederholungen gestartet.
- GitHub-Repository am 11.11.2026 erneut gelesen: **private**. Ältere öffentliche Sichtbarkeitsangaben bleiben historische Befunde.
- Vorhandene `codemagic.yaml` als private Alternative um dieselbe native Simulator-/Dock-Prüfung und private XCResult-Artefakte ergänzt. Hier keine Codemagic-API-Zugangsdaten konfiguriert; Prüfung einer Browsersitzung wegen wiederholter Browser-Zeitüberschreitung nicht abschließbar. Kein Codemagic-Build gestartet.
- Nutzer nach verfügbarem Actions-Budget oder vorhandenem Codemagic-Zugang gefragt. Alle weiteren lokalen Prüfungen/Patches weiter möglich; echte Glass-/Signierungs-/Installationsabnahme benötigt einen verfügbaren Mac-Buildweg. Retina-Crop rechnet XCTest-Punkte explizit in Screenshot-Pixel um.

## 2026-11-11 — Standard-Runner läuft; integrierte Gesamttests erfolgreich

- Finanzielle Vorgabe: keine Budget-/Zahlungs-/Ausgabenlimits ändern, die Rechnungen ermöglichen. Keine solche Einstellung oder Repo-Sichtbarkeit verändert. GitHub meldet das Repository jetzt unabhängig von dieser Arbeit öffentlich; Standard-Runner verfügbar.
- [42998639557](https://github.com/Redurbabat/Red-Fit/actions/runs/42998639557) auf `64ec9b32`: echte Simulator- und Gerätekompilierung sowie IPA-Paket-/Bundle-ID-Prüfung erfolgreich. Nativer UI-Test bei Erstellung dieser Ergänzung noch in Arbeit; kein bestätigtes Dock-Bild und keine iPhone-Installation behauptet.
- [42999856109](https://github.com/Redurbabat/Red-Fit/actions/runs/42999856109): **666 Testdateien, 8.006/8.006 Tests**, Web- und mobiler Original-App-Build erfolgreich. Heruntergeladenen JSON-Bericht und vollständigen Test-Log geprüft. Damit ist der finale Produktionscode auch auf sauberem Linux regressionsgeprüft.
- Alter temporärer Agent-04/Nutrition-Merge-Job entfernt; die native Prüfung gehört zum integrierten `red-fit-iphone.yml`. Die Linux-Ernährungs-/Safari-Prüfungen bleiben bestehen.
- Manueller iPhone-Export ergänzt: nur öffentlicher RSA-Empfängerschlüssel an CI, IPA mit AES-256-GCM und RSA-OAEP/SHA-256 verschlüsselt. Privater Schlüssel bleibt lokal unter ignoriertem `.red-fit-qa/`; keine öffentliche Klartext-IPA. Artefakt max. ein Tag. Lokaler Rundlauf, falscher Schlüssel, manipuliertes Chiffrat und Überschreibschutz bestanden; zusammen mit vorhandenen QA-Harness-/iOS-Baseline-Tests **15/15**.
- Noch offen: tatsächliches natives UI-Ergebnis, lokaler Download und erneute Paketprüfung der verschlüsselten IPA, gültiges Signing sowie Installation auf dem echten iPhone. Keine neuen Zahlungs-/Signierungsdaten angefordert oder gespeichert.

### Native Diagnose nach Laufabschluss

- Lauf `42998639557`: UIKit-Root und beide Builds kompilieren; nativer Test findet trotzdem nur den Web-Dock. Ursache im tatsächlich installierten Capacitor-Quellcode nachvollzogen: `prepareWebView` ersetzt `userContentController` **nach** `webViewConfiguration(for:)`. Damit gingen Nachrichtenkanal und Test-Startskript verloren.
- Handler und Startskript in späteres `webView(with:configuration:)` verschoben; dieses gibt weiterhin `super.webView` zurück. Ein neuer Guard prüft genau diese Lebenszyklusgrenze (**8/8 native Dock-Guards** bestanden). Keine zweite WebView, keine neue Fachlogik und keine Aufweichung des lokalen Datenmodus.
- Simulator-Hierarchie enthält mehrere virtuelle AX-WebView-Knoten für dieselbe WKWebView. Test prüft deshalb die tatsächliche Anzahl nativer WKWebView-Instanzen über eine nur beim Teststart sichtbare Diagnose, einschließlich nach Tabwechseln. Die native Tab-Bar selbst muss weiterhin als echte UIKit-TabBar existieren.
- Überholten PR-Mac-Lauf `43001236680` abgebrochen; korrigierten nativen Lauf mit verschlüsseltem IPA-Empfänger starten. Xcode-`-quiet` verhindert, dass Routine-Kompilierausgabe die aktuellen UI-Testzeilen im Live-Log verdrängt.

### Native SDK-Datenschutz beim iPhone-Paket

- Google ML Kit für den ursprünglichen Barcode-Scanner dokumentiert eigene Diagnose-/Nutzungsdaten (https://developers.google.com/ml-kit/ios-data-disclosure). Das wird durch JavaScript-CSP nicht verhindert. Kein tatsächlich beobachteter persönlicher Datentransfer behauptet; das SDK wird vorsorglich vollständig aus dem iOS-Plugin-Allowlist/Podfile genommen.
- Bestehender lokaler `CameraScan`/`scan-web`-QR-/1D-Leser verarbeitet Kamera und Bilder; manuelle Eingabe bleibt erhalten. Lokaler Modus verweigert auch direkte Aufrufe des ML-Kit-Pfads vor dem Plugin-Import. Android-Paket separat prüfen, bevor es ausgeliefert wird.
- `build:ios` prüft die tatsächlich synchronisierten Pods, Pod-Lock und Plugin-Registry. IPA-Verifier prüft das echte Archiv auf ausgeschlossene SDK-Frameworks und Scanner-Registrierung; Selbsttest **7/7** bestanden.
- **69/69** Tests für lokalen Scanner, Channel, QR/Barcode-Decodierung und Check-In bestanden. Mobiler Vite-Produktionsbuild ebenfalls bestanden. Gesamttests auf neuem Commit erneut per CI; bisheriger voller 8.006er-Lauf bezieht sich auf den vorigen Produktionsstand.

## 2026-11-15 — Startseite im Referenz-Stil, letzte sichtbare openGym-Namen

- **Namen:** Die letzten sichtbaren openGym-Reste heißen jetzt RED Fit.
  - Programm-Export `red-fit-programm-*.json`, geteiltes Trainingsbild `red-fit-training-*.png`.
  - Fehlermeldung beim Import, Garmin-Text „Warte aufs Handy“ in 17 Sprachen (neu erzeugt), Garmin-Ersatzname für Trainings, Android-Debugname.
  - **Unverändert:** interne Kennungen wie Dateispiegel, IndexedDB, URL-Schemes, Widget-`kind`, Xcode-Targets und Android-Paket. Ebenso der Drittlizenzhinweis „Media licensed for use in openGym only“ und der Importhinweis auf die alte openGym-App.
- **Native Startseite** (`ios/App/App/REDFitHomeView.swift`, eingetragen in `ios/ci/add-swiftui.rb`):
  - Begrüßung mit optionalem Namen (Mehr → Profil, nur auf dem Gerät), Wochenbalken und „n T übrig“.
  - Streak-Flamme und Kalender als System-Toolbar (iOS-26-Glas).
  - Karte mit Fortschrittsfoto und Wochenziel in % (aus `weekLeft`/`week`), dazu Check-in-Countdown bis Wochenende.
  - Wasserflasche mit Füllstand im Verhältnis zum Wasserziel und +250-ml-Knopf. Die IDs `redfit-add-water` und `redfit-water-total` bleiben.
  - Karte „Mahlzeiten des Tages“ mit kcal und % vom Ziel.
  - Trainingsleiste mit den vorhandenen lokalen Übungsvorführungen (`RFExerciseMedia`); nur die vorderste Karte spielt.
- **Keine Doppelungen:**
  - Woche, Streak und nächstes Training kommen unverändert aus `buildWidgetSnapshot` (`lib/widgets.js`).
  - `ProgressBar` und `FreezeFlakes` werden aus `WidgetViews.swift` wiederverwendet, ebenso Verlauf, Übungsdetail und 3D-Coach.
  - Neu ist nur die Wasserflasche; eine solche Ansicht gab es nicht.
- **Bridge:**
  - Neues Snapshot-Feld `home` mit `widget`, `plan`, `exercises` und `latestPhoto`.
  - Neue Aktion `photoThumb`: verkleinertes neuestes Foto, nur im Speicher.
  - Neue Route `/progress-photos`.
- **Behobene Prüfungsfehler:**
  - `verify-ios-identity.mjs` lehnte die committeten Erweiterungs-IDs (`<appId>.widgets` usw.) als Haupt-ID ab. Er prüft jetzt nur die Haupt-ID; Regressionstest ergänzt.
  - Der Bridge-Test zur Gekocht-Umrechnung war wegen zufälliger ID-Sortierung wackelig und liest den Eintrag jetzt über seine ID.
- **Bekannt offen:** `verify-native-tabbar.test.mjs` Fall 8 erwartet eine Startargument-Zeile, die schon vor dieser Änderung fehlte (7/8).
- **Nachweise (lokal, Mac mit Xcode 27.2, Simulator iOS 27.2 „RED Fit Native QA“):**
  - Vitest gesamt: **670 Dateien, 8.033/8.033** bestanden. `test:ios-identity-unit`: 13/13. IPA-Verifier-Selbsttest: 7/7.
  - Simulator- und Gerätebuild (`CODE_SIGNING_ALLOWED=NO`) erfolgreich. Unsignierte IPA mit `verify-unsigned-ipa.py` geprüft: 5 native Bundles, `ch.redurbabat.redfit`, SHA-256 `9a6e19a2…5eafaa`.
  - XCUITest `testNativeNavigationWaterAndColdRestart` **bestanden**; er war im Lauf vom 15.11. 17 Uhr noch rot.
  - `testHomeDashboard…` wird vom Simulatorabsturz des Systemdienstes `AppIntentsLiveEntityService` abgebrochen: XPC-Berechtigungsprüfung, kein App-Code im Stack, betrifft die unsignierte App. Die geprüften Wege (Verlauf öffnen und schließen, Mahlzeitenkarte → Ernährung, Wasser +250 ml und dauerhaft gespeichert, Tabwechsel, Übungsleiste mit Vorführung) wurden von Hand im Simulator bestätigt.
  - `testNativePlanExerciseAndWorkout` schlägt wie schon vorher an derselben Stelle fehl („Satz abschließen“ statt „zurücknehmen“); das ist nicht Teil dieser Änderung.
  - **Nicht nachgewiesen:** Signierung und Installation auf einem echten iPhone.

## 2026-11-15 (Abend) — Grün, Animationen, Garmin-iPhone-Seite, Fotos, Wasser, Tests

- **Farbe:**
  - Standardakzent ist `lime` (#30d158); ein gespeichertes `red` der Bordeaux-Zeit wird ohne Umschreiben grün gezeichnet.
  - Rot ist nicht mehr wählbar.
- **Startseite:**
  - Gestaffelter Einstieg und Zoom-Übergänge (Training, Übungsdetail).
  - Scroll-Übergang der Übungsleiste, Druckrückmeldung, Symbol-Effekte; „Bewegung reduzieren“ wird beachtet.
  - Alle nativen Tabs teilen Hintergrund und Kartenfarbe der Startseite (`rfScreen()`).
- **Fortschrittsfotos nativ:**
  - Kamera und Fotomediathek über die Bridge-Aktion `addPhoto`. Sie nutzt `ingestMediaFile`, den lokalen Medienspeicher und `fileProgressPhoto`.
  - Der Vergleich bleibt der vorhandene der Originalansicht.
- **Wasser:**
  - Langes Drücken bietet 150/330/500/750 ml; „Rückgängig“ für den letzten Eintrag über die neue Aktion `removeWater`, die nur diese ID löscht.
  - Ein älteres Backup kann einen entfernten Eintrag beim Import wieder zusammenführen.
- **Backup:** Der Begrüßungsname steht optional als `profile.displayName` im `redfit-ios`-Backup und wird beim Import angeboten.
- **Garmin:** Die iPhone-Seite steht in `REDFitGarminLink.swift`. Aktiv wird sie erst mit `ConnectIQ.xcframework`, das der Eigentümer nach Annahme der Garmin-Lizenz besorgen muss.
- **Tests repariert:**
  - `verify-native-tabbar` Fall 8 erlaubt zusätzliche Test-Startargumente (8/8).
  - Der Plan-XCUITest wartet auf den bestätigten Satzstatus und setzt einen alten Simulatorzustand zurück.
  - Ein doppeltes Speichern beim Abhaken mit offener Tastatur ist behoben.
- **Start:** Ein normaler Start dauert im Simulator 6–10 s (JS-Kern ~6 s). Die ~1 min trat nur beim ersten Start nach der Installation auf.
- **Größe:** Das IPA besteht zu ~215 MB aus den offline mitgelieferten Übungsanimationen (6.554 MP4 + WebP); ohne Verlust nicht kleiner. Der Release-Build ist ~10 MB kleiner und optimiert.
- **Nachweise:**
  - Vitest **670 Dateien, 8.039/8.039**.
  - Simulator-Build sowie Debug- und Release-Gerätebuild erfolgreich; Release-IPA mit `verify-unsigned-ipa.py` geprüft.
  - Nicht nachgewiesen: Garmin gegen das echte SDK, signierte Installation auf dem iPhone.
