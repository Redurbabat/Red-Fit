/** Dependency-free checks for the pure helpers of tools/pr11-src-abgleich.mjs.
 * Run: node --test tools/pr11-src-abgleich.selftest.mjs
 * (also discovered by tools/offline-regressions.mjs). No git, no gh, no network.
 */
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  cell,
  checkMarkers,
  classifyFile,
  countTests,
  extractMarkers,
  isAlreadyInBase,
  isAsConstOnlyHunk,
  isEscapedNewlineFix,
  KNOWN_FRAMEWORK_MARKERS,
  NAMED_FILES,
  parseArgs,
  parseNameStatus,
  parseUnifiedDiff,
  renderColumn,
  renderMarkdown,
  renderStatusBlock,
  selectorMarkers,
  sourceFileFor,
  splitExpected,
  tagHunk,
  VERDICTS,
} from "./pr11-src-abgleich.mjs";

// The known #11 fix: literal backslash-n inside a selector line, split into two lines.
const cssDiff = String.raw`diff --git a/src/styles/components.css b/src/styles/components.css
index 1111111..2222222 100644
--- a/src/styles/components.css
+++ b/src/styles/components.css
@@ -20 +20,2 @@ .btn {
-.btn:active,\n.btn[data-pressed="true"] {
+.btn:active,
+.btn[data-pressed="true"] {
@@ -76 +77,2 @@ .icon-btn {
-.icon-btn:active,\n.icon-btn[data-pressed="true"] {
+.icon-btn:active,
+.icon-btn[data-pressed="true"] {
\ No newline at end of file
`;

const modalDiff = `diff --git a/src/components/feedback/Modal.tsx b/src/components/feedback/Modal.tsx
index 3333333..4444444 100644
--- a/src/components/feedback/Modal.tsx
+++ b/src/components/feedback/Modal.tsx
@@ -145 +145 @@ export function BottomSheet
-    role: "dialog",
+    role: "dialog" as const,
`;

const bottomNavTestOnMain = `import { describe, expect, it } from "vitest";
describe("dock", () => {
  it("keeps all five destinations", () => {
    const links = [...doc.querySelectorAll("nav[aria-label='Hauptnavigation'] a")];
    expect(links.map((link) => link.getAttribute("aria-label"))).toEqual([]);
    expect(links.map((link) => link.getAttribute("href"))).toEqual([]);
  });
  it("marks the active subroute", () => {
    expect(doc.querySelector("a[aria-current='page']")?.getAttribute("href")).toBe("/training");
  });
  it("starts expanded", () => {
    expect(doc.querySelector("nav")?.getAttribute("data-dock-state")).toBe("expanded");
  });
});
`;

const bottomNavSource = `<nav aria-label="Hauptnavigation" data-dock-state={state} data-active-index={index}>
  <NavLink className="bottom-nav__item" data-pressed={pressed ? "true" : undefined} />
</nav>`;

const hunksOf = (diff) => parseUnifiedDiff(diff);

test("parseArgs: defaults, flags, and missing values", () => {
  const d = parseArgs([]);
  assert.equal(d.pr, 11);
  assert.equal(d.branch, "agent/redfit-02-red-morph-ui");
  assert.equal(d.base, "origin/main");
  assert.equal(d.mergedPr, 10);
  assert.equal(d.fetch, true);
  assert.equal(d.status, true);
  const a = parseArgs(["--pr", "13", "--branch", "agent/redfit-04-ios-android", "--merged-pr", "8", "--no-fetch", "--no-status", "--check"]);
  assert.equal(a.pr, 13);
  assert.equal(a.branch, "agent/redfit-04-ios-android");
  assert.equal(a.mergedPr, 8);
  assert.equal(a.fetch, false);
  assert.equal(a.status, false);
  assert.equal(a.check, true);
  assert.throws(() => parseArgs(["--branch"]), /Usage/);
  assert.throws(() => parseArgs(["--branch", "--no-fetch"]), /Usage/);
  assert.throws(() => parseArgs(["--pr", "elf"]), /Usage/);
  assert.throws(() => parseArgs(["--merge"]), /Usage/);
});

test("parseNameStatus: A/M/D and renames with score", () => {
  const parsed = parseNameStatus("M\tsrc/styles/components.css\nA\tsrc/components/ui/Button.test.tsx\nR097\tsrc/a.ts\tsrc/b.ts\nD\tsrc/old.ts\n\n");
  assert.deepEqual(parsed, [
    { status: "M", path: "src/styles/components.css" },
    { status: "A", path: "src/components/ui/Button.test.tsx" },
    { status: "R", oldPath: "src/a.ts", path: "src/b.ts", score: 97 },
    { status: "D", path: "src/old.ts" },
  ]);
  assert.deepEqual(parseNameStatus(""), []);
});

test("parseUnifiedDiff: hunks per @@, file headers and «No newline» skipped, two files separated", () => {
  const hunks = hunksOf(cssDiff);
  assert.equal(hunks.length, 2);
  assert.equal(hunks[0].header, "@@ -20 +20,2 @@ .btn {");
  assert.deepEqual(hunks[0].removed, [String.raw`.btn:active,\n.btn[data-pressed="true"] {`]);
  assert.deepEqual(hunks[0].added, [".btn:active,", '.btn[data-pressed="true"] {']);
  assert.equal(hunks[1].added.length, 2, "the «\\ No newline» marker must not become an added line");
  const both = hunksOf(`${cssDiff}${modalDiff}`);
  assert.equal(both.length, 3);
  assert.deepEqual(both[2].removed, ['    role: "dialog",']);
  assert.equal(hunksOf("").length, 0);
});

test("isEscapedNewlineFix: only the exact split of a literal backslash-n counts", () => {
  const [fix] = hunksOf(cssDiff);
  assert.equal(isEscapedNewlineFix(fix), true);
  assert.equal(isEscapedNewlineFix({ ...fix, added: [".btn:active,", ".btn[data-pressed='true'] {"] }), false, "a changed quote style is not the same fix");
  assert.equal(isEscapedNewlineFix({ ...fix, added: [".btn:active {"] }), false);
  assert.equal(isEscapedNewlineFix({ header: "", removed: [".btn {"], added: [".btn, .x {"], context: [] }), false, "no literal \\n → not this fix");
  assert.equal(isEscapedNewlineFix({ header: "", removed: [], added: ["x"], context: [] }), false);
  assert.equal(isEscapedNewlineFix(undefined), false);
});

test("isAsConstOnlyHunk: true for « as const» only, false for any other change", () => {
  const [asConst] = hunksOf(modalDiff);
  assert.equal(isAsConstOnlyHunk(asConst), true);
  assert.equal(isAsConstOnlyHunk({ ...asConst, added: ['    role: "alertdialog" as const,'] }), false);
  assert.equal(isAsConstOnlyHunk({ ...asConst, added: asConst.removed }), false, "identical lines are not a change");
  assert.equal(isAsConstOnlyHunk({ header: "", removed: ["a"], added: ["a", "b as const"], context: [] }), false);
});

test("isAlreadyInBase and tagHunk: priority selector-fix › as-const › in-main › other", () => {
  const base = ".foo-bar {\n  color: red;\n}\n";
  const inMain = { header: "@@", removed: [], added: [".foo-bar {", "  color: red;"], context: [] };
  assert.equal(isAlreadyInBase(inMain, base), true);
  assert.equal(isAlreadyInBase({ ...inMain, added: ["}", "{"] }, base), false, "only trivial lines prove nothing");
  assert.equal(isAlreadyInBase({ ...inMain, added: ["  color: blue;"] }, base), false);
  assert.equal(isAlreadyInBase(inMain, null), false);
  assert.equal(tagHunk(hunksOf(cssDiff)[0], base), "selector-fix");
  assert.equal(tagHunk(hunksOf(modalDiff)[0], base), "as-const");
  assert.equal(tagHunk(inMain, base), "in-main");
  assert.equal(tagHunk({ header: "@@", removed: ["  color: red;"], added: ["  color: blue;"], context: [] }, base), "other");
});

test("selectorMarkers and extractMarkers: classes, attribute names and quoted values from selector calls", () => {
  assert.deepEqual(selectorMarkers("nav[aria-label='Hauptnavigation'] a.bottom-nav__item[data-pressed=\"true\"]").sort(),
    ["Hauptnavigation", "aria-label", "bottom-nav__item", "data-pressed", "true"]);
  assert.deepEqual(selectorMarkers("a[href='/a.b']"), ["href", "/a.b"], "a dot inside an attribute value is not a class");
  assert.deepEqual(extractMarkers(bottomNavTestOnMain),
    ["Hauptnavigation", "aria-current", "aria-label", "data-dock-state", "href", "page"]);
  assert.deepEqual(extractMarkers("x.querySelector(`.btn--${variant}`); y.toHaveClass('btn--small'); z.getByRole(\"dialog\")"),
    ["btn--small", "dialog"], "template strings with ${} are skipped");
  assert.deepEqual(extractMarkers(""), []);
});

test("checkMarkers: found, dynamic (prefix before --/__ exists), missing; framework markers count as found", () => {
  const corpus = 'className={["btn", `btn--${variant}`].join(" ")} aria-label="Schliessen"';
  const r = checkMarkers(["btn", "btn--primary", "modal__close", "Schliessen", "aria-current", "page"], corpus);
  assert.deepEqual(r.found, ["btn", "Schliessen", "aria-current", "page"]);
  assert.deepEqual(r.dynamic, ["btn--primary"]);
  assert.deepEqual(r.missing, ["modal__close"]);
  assert.deepEqual(checkMarkers(["x"], null).missing, ["x"]);
  assert.deepEqual(checkMarkers(["aria-current"], null, []).missing, ["aria-current"], "known list is overridable");
  assert.ok(KNOWN_FRAMEWORK_MARKERS.includes("aria-current"));
});

test("countTests, sourceFileFor, splitExpected", () => {
  assert.equal(countTests(bottomNavTestOnMain), 3);
  assert.equal(countTests("it.skip('a', () => {});\ntest('b', () => {});\n  // it('c')"), 2);
  assert.equal(countTests(null), 0);
  assert.equal(sourceFileFor("src/components/ui/Button.test.tsx"), "src/components/ui/Button.tsx");
  assert.equal(sourceFileFor("src/styles/mobile.css"), null);
  const files = [...NAMED_FILES.slice(0, 4), "src/components/feedback/Modal.test.tsx"];
  const s = splitExpected(files);
  assert.deepEqual(s.named, NAMED_FILES.slice(0, 4));
  assert.deepEqual(s.missingNamed, ["src/styles/mobile.css"]);
  assert.deepEqual(s.extra, ["src/components/feedback/Modal.test.tsx"]);
});

test("classifyFile: deleted, identical, new non-test, new test (useful / anpassen / component missing)", () => {
  assert.equal(classifyFile({ path: "src/x.ts", status: "D" }).verdict, VERDICTS.deleted);
  const same = classifyFile({ path: "src/styles/mobile.css", status: "M", identicalToBase: true, hunks: hunksOf(cssDiff) });
  assert.equal(same.verdict, VERDICTS.inMain);
  assert.equal(same.take, "nichts");
  assert.equal(classifyFile({ path: "src/new.ts", status: "A", branchContent: "a\nb\n" }).verdict, VERDICTS.newFile);

  const useful = classifyFile({ path: "src/components/layout/BottomNav.test.tsx", status: "A", branchContent: bottomNavTestOnMain, componentSource: bottomNavSource });
  assert.equal(useful.verdict, VERDICTS.useful);
  assert.match(useful.evidence[0], /^3 Testfälle, 6 Markup-Marker: 6 auf main gefunden$/);

  const adapt = classifyFile({ path: "src/components/ui/Button.test.tsx", status: "A",
    branchContent: 'it("x", () => { el.querySelector(".btn__spinner"); el.getAttribute("data-pressed"); })',
    componentSource: 'className="btn" data-pressed={p}' });
  assert.equal(adapt.verdict, VERDICTS.usefulAdapt);
  assert.match(adapt.take, /1 Marker fehlen auf main/);
  assert.match(adapt.evidence[0], /fehlen auf main: btn__spinner/);

  const noComponent = classifyFile({ path: "src/components/feedback/Modal.test.tsx", status: "A", branchContent: 'it("x", () => {})', componentSource: null });
  assert.equal(noComponent.verdict, VERDICTS.usefulAdapt);
  assert.match(noComponent.evidence.join(" "), /Komponente auf main nicht gefunden/);
});

test("classifyFile (modified): selector-fix only → noch nützlich with the hunk headers as Zeilen-Patch", () => {
  const r = classifyFile({ path: "src/styles/components.css", status: "M", hunks: hunksOf(cssDiff), baseContent: ".btn {}", branchContent: ".btn {}" });
  assert.equal(r.verdict, VERDICTS.useful);
  assert.match(r.take, /nur die 2 Selektor-Hunks als Zeilen-Patch \(@@ -20 \+20,2 @@ \.btn \{ @@ -76 \+77,2 @@ \.icon-btn \{\)/);
  assert.match(r.evidence[0], /2 Hunks \(-U0\): 2 Selektor-Fix \(\\n\), 0 nur as const, 0 schon in main, 0 andere/);
});

test("classifyFile (modified): as const only → überholt; the lost GlassSurface is named", () => {
  const r = classifyFile({ path: "src/components/feedback/Modal.tsx", status: "M", hunks: hunksOf(modalDiff),
    baseContent: 'import { GlassSurface } from "../../design/red-morph/GlassSurface";\nrole: "dialog",', branchContent: 'role: "dialog" as const,' });
  assert.equal(r.verdict, VERDICTS.outdated);
  assert.match(r.take, /optionaler Ein-Wort-Patch «as const» \(@@ -145 \+145 @@ export function BottomSheet\)/);
  assert.ok(r.evidence.some((e) => /GlassSurface nicht, main nach #10 schon/.test(e)), "the warning against a whole-file takeover must be in the evidence");
  const noWarning = classifyFile({ path: "src/components/feedback/Modal.tsx", status: "M", hunks: hunksOf(modalDiff), baseContent: "x", branchContent: "y" });
  assert.equal(noWarning.evidence.some((e) => /GlassSurface/.test(e)), false);
});

test("classifyFile (modified): mixed fix + as const → teils nützlich; unknown hunks → einzeln bewerten; all in main → schon in main", () => {
  const mixed = classifyFile({ path: "src/a.css", status: "M", hunks: [...hunksOf(cssDiff), ...hunksOf(modalDiff)] });
  assert.equal(mixed.verdict, VERDICTS.partly);
  assert.match(mixed.take, /2 Selektor-Hunks als Zeilen-Patch/);

  const other = { header: "@@ -5 +5 @@", removed: ["  color: red;"], added: ["  color: blue;"], context: [] };
  const review = classifyFile({ path: "src/styles/mobile.css", status: "M", hunks: [...hunksOf(cssDiff), other],
    baseContent: "GlassSurface", branchContent: "plain" });
  assert.equal(review.verdict, VERDICTS.review);
  assert.match(review.take, /1 Hunks ohne bekanntes Muster im Diff lesen \(@@ -5 \+5 @@\); 2 Selektor-Hunks nützlich/);
  assert.match(review.take, /nie ganze Datei übernehmen/);

  const inMain = classifyFile({ path: "src/a.css", status: "M", baseContent: ".foo-bar {\n  color: red;\n}",
    hunks: [{ header: "@@", removed: [], added: [".foo-bar {", "  color: red;"], context: [] }] });
  assert.equal(inMain.verdict, VERDICTS.inMain);
  assert.equal(classifyFile({ path: "src/a.css", status: "M", hunks: [] }).verdict, VERDICTS.inMain);
});

test("classifyFile (modified test): new it-blocks are counted and their markers checked on main", () => {
  const added = [
    '  it("marks the pressed item", () => {',
    '    expect(doc.querySelector("a[data-pressed=\'true\']")).not.toBeNull();',
    "  });",
  ];
  const hunk = { header: "@@ -40,0 +41,3 @@", removed: [], added, context: [] };
  const ok = classifyFile({ path: "src/components/layout/BottomNav.test.tsx", status: "M", hunks: [hunk], baseContent: bottomNavTestOnMain, componentSource: bottomNavSource });
  assert.equal(ok.verdict, VERDICTS.partly);
  assert.match(ok.take, /^1 neue Testfälle einzeln übertragen \(@@ -40,0 \+41,3 @@\), bestehende Fälle behalten$/);
  assert.match(ok.evidence[1], /1 neue Testfälle in den anderen Hunks, 2 Markup-Marker: 2 auf main gefunden/);

  const stale = classifyFile({ path: "src/components/layout/BottomNav.test.tsx", status: "M", hunks: [hunk], baseContent: bottomNavTestOnMain, componentSource: '<nav aria-label="Hauptnavigation" />' });
  assert.equal(stale.verdict, VERDICTS.usefulAdapt);
  assert.match(stale.take, /2 Marker an heutiges Markup anpassen/);
});

const sampleFiles = [
  { path: "src/styles/components.css", status: "M", diffText: cssDiff, branchLines: 700, sourcePath: null, componentFound: false,
    result: { verdict: VERDICTS.useful, take: "nur die 2 Selektor-Hunks als Zeilen-Patch (@@ -20 +20,2 @@)", evidence: ["2 Hunks"] } },
  { path: "src/components/feedback/Modal.tsx", status: "M", diffText: modalDiff, branchLines: 180, sourcePath: null, componentFound: false,
    result: { verdict: VERDICTS.outdated, take: "optionaler Ein-Wort-Patch", evidence: ["1 Hunk | as const"] } },
  { path: "src/components/feedback/Modal.test.tsx", status: "A", diffText: "+++ b/x\n+import x\n+it('a')", branchLines: 2, sourcePath: "src/components/feedback/Modal.tsx", componentFound: true,
    result: { verdict: VERDICTS.inMain, take: "nichts", evidence: ["identisch"] } },
];

test("renderColumn: grouped by verdict in the Auftrag's order, every file named with its take", () => {
  const col = renderColumn(sampleFiles);
  assert.ok(col.startsWith("**schon in main:** `src/components/feedback/Modal.test.tsx` (nichts)"), col);
  assert.ok(col.indexOf("**abweichend, aber überholt:**") < col.indexOf("**noch nützlich:**"));
  assert.match(col, /`src\/styles\/components\.css` \(nur die 2 Selektor-Hunks als Zeilen-Patch \(@@ -20 \+20,2 @@\)\)/);
  assert.equal(renderColumn([]), "keine src/-Datei im Diff");
});

const sampleReport = {
  date: "2026-12-29", cwd: "C:/repo", head: "abc1234", base: "origin/main", baseSha: "0154d7b5",
  pr: 11, branch: "agent/redfit-02-red-morph-ui", branchSource: "gh pr view", refSha: "deadbee", mergeBase: "c0ffee1",
  ahead: 4, behind: 12, mergedPr: 10,
  merged: { sha: "feedface01", subject: "Merge pull request #10 from x/y", inBranch: false },
  allFiles: ["vendor/a.js", ...sampleFiles.map((f) => f.path)],
  expectation: splitExpected(sampleFiles.map((f) => f.path)),
  files: sampleFiles,
  log: ["git fetch --all --prune: exit 0"],
  outRel: ".red-loop-anhang/pr11-src-abgleich.gemessen.md",
};

test("renderMarkdown: measured sixth file, missing named files, position to #10, pipes escaped, read-only wording", () => {
  const md = renderMarkdown(sampleReport);
  assert.match(md, /\| `src\/components\/feedback\/Modal\.test\.tsx` \| neu \| \*\*nein → die sechste Datei aus der Rohliste\*\* \|/);
  assert.match(md, /\*\*Im Auftrag genannt, aber nicht im Diff:\*\* `src\/components\/layout\/BottomNav\.test\.tsx`, `src\/components\/ui\/Button\.test\.tsx`, `src\/styles\/mobile\.css`\./);
  assert.match(md, /\*\*nicht im Branch\*\*, der Branch basiert vor #10/);
  assert.match(md, /Branch gesamt 4 Dateien, davon 3 unter `src\/`, 1 unter `vendor\/`/);
  assert.match(md, /1 Hunk \\\| as const/, "pipes in evidence must not break the table");
  for (const row of md.match(/^\| `src\/styles\/components\.css` \|.*$/gm) ?? []) {
    const cells = row.split(/(?<!\\)\|/).length - 2;
    assert.ok(cells === 3 || cells === 5, `row has ${cells} cells: ${row}`);
  }
  assert.match(md, /## 3\. Spalte «umbauen: was davon»/);
  assert.match(md, /Neue Datei, 2 Zeilen; Komponente auf main: `src\/components\/feedback\/Modal\.tsx` gefunden/);
  assert.doesNotMatch(md, /git checkout|git merge /, "the report must stay read-only towards git");

  const inBranch = renderMarkdown({ ...sampleReport, merged: { ...sampleReport.merged, inBranch: true } });
  assert.match(inBranch, /\*\*im Branch enthalten\*\*, der Branch basiert also nach #10/);
  const unknown = renderMarkdown({ ...sampleReport, merged: { sha: null, subject: null, inBranch: null, note: "kein Commit mit «#10» im Titel auf origin/main" } });
  assert.match(unknown, /nicht gefunden \(kein Commit mit «#10» im Titel auf origin\/main\); Lage des Branches zu #10 offen/);
  const empty = renderMarkdown({ ...sampleReport, files: [], allFiles: [], expectation: splitExpected([]) });
  assert.match(empty, /keine src\/-Datei im Diff/);
});

test("renderStatusBlock: one line per file, sixth file named, column text ready for the PR table", () => {
  const block = renderStatusBlock(sampleReport);
  assert.match(block, /^\n## 2026-12-29 — #11 src\/-Dateien gegen origin\/main gemessen \(tools\/pr11-src-abgleich\.mjs\)/);
  assert.match(block, /basiert \*\*vor\*\* dem Merge von #10/);
  assert.match(block, /Sechste Datei \(nicht im Auftrag genannt\): `src\/components\/feedback\/Modal\.test\.tsx`; im Auftrag genannt, aber nicht im Diff: `src\/components\/layout\/BottomNav\.test\.tsx`/);
  assert.equal((block.match(/^ {2}- `src\//gm) ?? []).length, 3);
  assert.match(block, /\*\*Spalte «umbauen: was davon» \(in die PR-Tabelle übertragen\):\*\* \*\*schon in main:\*\*/);
  assert.match(block, /Nicht geprüft:\*\* Testlauf der Branch-Tests auf main/);
  assert.doesNotMatch(block, /git checkout|git merge /);
});

test("cell: escapes pipes and flattens line breaks", () => {
  assert.equal(cell("a | b\nc"), "a \\| b c");
  assert.equal(cell(undefined), "");
});
