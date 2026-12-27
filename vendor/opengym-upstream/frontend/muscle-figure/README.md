# 3D-Muskelfigur

Quelle: **human-muscle-rig** v1.1.1 von Robin Neubauer, https://github.com/robin38n/human-muscle-rig
(Code: MIT, Figur und Bewegungen: CC BY 4.0, nach BodyParts3D, © DBCLS). Vollständige Angaben: [NOTICE.md](../../NOTICE.md).

RED Fit zeigt den ganzen Betrachter des Projekts offline (`ios/App/App/muscle-figure/`,
geöffnet von `REDFitMuscleFigure.swift`). Hier liegen nur unsere Änderungen:

| Datei | Inhalt |
|---|---|
| `redfit.patch` | Farben, Muskelfasern, Licht und Schatten (`flesh.ts`), Schutz vor Ruckeln, deutsche Namen, Drehen um X/Y/Z, Hanteln in den Händen, Start mit einer Bewegung |
| `moves.py` | 12 eigene Bewegungen als Gelenkwinkel |
| `redfit/`, `redfit-female/` | die fertig berechneten Einzelbilder dieser Bewegungen (sonst rechnet das iPhone beim ersten Abspielen) |
| `bake.py` | nimmt neu berechnete Einzelbilder vom Betrachter entgegen (`hmr.frames(<Bewegung>)`) |
| `build.sh` | baut alles neu aus der Originalquelle |

**Neue Bewegung:** in `moves.py` zwei Stellungen (`pose`) und einen Ablauf (`clip`) mit Gelenkwinkeln schreiben.
In `redfit.ts` (im Patch) Gerät und beteiligte Muskeln eintragen, in `i18n.ts` den Namen. Eine neue Figur braucht es nie.
Nach jeder Änderung an einer Bewegung ihre Einzelbilder in `redfit/` und `redfit-female/` löschen und neu berechnen,
sonst spielt der Betrachter die alten. Beide Figuren ansehen: Die Frauenfigur hat andere Beinlängen.
Die Muskelangaben unserer Bewegungen sind Trainingslehre, keine Messung.
