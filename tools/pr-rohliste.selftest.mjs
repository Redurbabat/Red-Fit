#!/usr/bin/env node
/** No-dependency tests for the pure helpers of tools/pr-rohliste.mjs (no git/gh needed). */
import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ageInDays, branchMatchesExpected, buildColumn, classifyFiles, compareMapping, conflictColumn,
  DEFAULT_EXPECTED_MAPPING, formatDuration, gitSupportsWriteTree, guessBranchByTitle, interpretMergeTree,
  isOwnWorktreePath, MAPPING_BRANCH_PREFIXES, matchesOnly, overlappingFiles, parseArgs, parseDiffStat,
  parseMergeTreeConflicts, parseOnly, parseShortstat, renderMappingSection, renderMarkdown, renderStatusBlock,
  shouldBuild, SPARSE_DIRS, summarizeMapping, verifySummary,
} from "./pr-rohliste.mjs";

/** The eight PRs from the owner's list with the branches measured on 2026-12-29. */
const MEASURED_ITEMS = [
  { number: 20, branch: "claude/fuenfzig", branchSource: "gh pr list (headRefName)" },
  { number: 14, branch: "agent/redfit-05-windows-quality", branchSource: "gh pr list (headRefName)" },
  { number: 18, branch: "feat/red-id-home-web", branchSource: "gh pr list (headRefName)" },
  { number: 17, branch: "integration/red-fit-opengym-iphone-20261110", branchSource: "gh pr list (headRefName)" },
  { number: 15, branch: "agent/redfit-03-nutrition", branchSource: "gh pr list (headRefName)" },
  { number: 13, branch: "agent/redfit-04-ios-android", branchSource: "gh pr list (headRefName)" },
  { number: 12, branch: "agent/redfit-01-opengym-training", branchSource: "gh pr list (headRefName)" },
  { number: 11, branch: "agent/redfit-02-red-morph-ui", branchSource: "gh pr list (headRefName)" },
];

test("branchMatchesExpected: exact or word-boundary prefix, origin/ ignored", () => {
  assert.equal(branchMatchesExpected("agent/redfit-01-opengym-training", "agent/redfit-01"), true);
  assert.equal(branchMatchesExpected("origin/feat/red-id-home-web", "feat/red-id-home-web"), true);
  assert.equal(branchMatchesExpected("feat/red-morph-bottom-dock-20261108", "feat/red-morph-bottom-dock"), true);
  assert.equal(branchMatchesExpected("agent/redfit-010", "agent/redfit-01"), false);
  assert.equal(branchMatchesExpected("agent/redfit-02-red-morph-ui", "feat/red-morph-bottom-dock"), false);
  assert.equal(branchMatchesExpected(null, "feat/x"), false);
  assert.equal(branchMatchesExpected("feat/x", null), false);
});

test("compareMapping: the eight owner PRs → 5 bestätigt, #11 korrigiert, #17/#20 ergänzt", () => {
  const rows = compareMapping(MEASURED_ITEMS, DEFAULT_EXPECTED_MAPPING.expected);
  assert.deepEqual(rows.map((r) => r.number), [11, 12, 13, 14, 15, 17, 18, 20]);
  const by = Object.fromEntries(rows.map((r) => [r.number, r]));
  assert.equal(by[12].result, "bestätigt");
  assert.equal(by[13].result, "bestätigt");
  assert.equal(by[14].result, "bestätigt");
  assert.equal(by[15].result, "bestätigt");
  assert.equal(by[18].result, "bestätigt");
  assert.equal(by[11].result, "korrigiert (erwartet feat/red-morph-bottom-dock, ist agent/redfit-02-red-morph-ui)");
  assert.equal(by[17].result, "ergänzt (vorher unbekannt)");
  assert.equal(by[17].actual, "integration/red-fit-opengym-iphone-20261110");
  assert.equal(by[20].result, "ergänzt (vorher unbekannt)");
  assert.equal(by[20].actual, "claude/fuenfzig");
  assert.equal(by[12].source, "gh pr list (headRefName)");
  assert.equal(summarizeMapping(rows), "5 bestätigt, 1 korrigiert (#11), 2 ergänzt, 0 nicht bestimmbar");
});

test("compareMapping: missing PR or branch is «nicht bestimmbar» with prefix candidates, never a claim", () => {
  const rows = compareMapping(
    [{ number: 12, branch: null, branchNote: "ohne gh kein PR-Titel" }],
    { 12: "agent/redfit-01", 18: "feat/red-id-home-web", 20: null },
    { remoteBranches: ["origin/agent/redfit-01-opengym-training", "agent/redfit-02-red-morph-ui", "feat/red-id-home-web"] },
  );
  assert.equal(rows[0].result, "nicht bestimmbar");
  assert.equal(rows[0].note, "ohne gh kein PR-Titel; Kandidaten nach Präfix: agent/redfit-01-opengym-training");
  assert.equal(rows[1].result, "nicht bestimmbar");
  assert.equal(rows[1].note, "PR nicht in der Liste; Kandidaten nach Präfix: feat/red-id-home-web");
  assert.equal(rows[2].result, "nicht bestimmbar");
  assert.equal(rows[2].note, "PR nicht in der Liste");
  assert.deepEqual(compareMapping([], {}), []);
  assert.deepEqual(compareMapping([], undefined), []);
});

test("guessBranchByTitle: hit only on an identical commit title; ambiguity and no hit return null", () => {
  const logs = {
    "claude/fuenfzig": ["Fuenfzig Selbsttests bündeln", "chore: gitattributes"],
    "agent/redfit-01-opengym-training": ["Training nach openGym", "wip"],
    "feat/red-id-home-web": ["RED ID Home Web", "Training nach openGym"],
  };
  assert.deepEqual(guessBranchByTitle("Fuenfzig Selbsttests bündeln", logs), { branch: "claude/fuenfzig", reason: "" });
  assert.deepEqual(guessBranchByTitle("  RED ID Home Web ", logs), { branch: "feat/red-id-home-web", reason: "" });
  const ambiguous = guessBranchByTitle("Training nach openGym", logs);
  assert.equal(ambiguous.branch, null);
  assert.equal(ambiguous.reason, "mehrdeutig: agent/redfit-01-opengym-training, feat/red-id-home-web");
  const none = guessBranchByTitle("Training nach opengym", logs); // case differs → no hit
  assert.equal(none.branch, null);
  assert.equal(none.reason, "kein Commit-Titel gleich dem PR-Titel");
  assert.equal(guessBranchByTitle("", logs).reason, "kein PR-Titel");
  assert.equal(guessBranchByTitle("x", undefined).branch, null);
});

test("MAPPING_BRANCH_PREFIXES and DEFAULT_EXPECTED_MAPPING match the Auftrag", () => {
  assert.deepEqual(MAPPING_BRANCH_PREFIXES, ["agent/", "feat/", "integration/", "claude/"]);
  assert.deepEqual(Object.keys(DEFAULT_EXPECTED_MAPPING.expected).map(Number).sort((a, b) => a - b), [11, 12, 13, 14, 15, 17, 18, 20]);
  assert.equal(DEFAULT_EXPECTED_MAPPING.expected[17], null);
  assert.equal(DEFAULT_EXPECTED_MAPPING.expected[20], null);
  assert.equal(DEFAULT_EXPECTED_MAPPING.expected[11], "feat/red-morph-bottom-dock");
});

test("renderMappingSection: table with Nr, erwartet, ermittelt, Quelle, Ergebnis; empty without mapping", () => {
  assert.deepEqual(renderMappingSection(undefined), []);
  assert.deepEqual(renderMappingSection({ rows: [] }), []);
  const rows = compareMapping(MEASURED_ITEMS, DEFAULT_EXPECTED_MAPPING.expected);
  const md = renderMappingSection({ source: "Besitzerliste 2026-12-29", mode: "pr", rows }).join("\n");
  assert.match(md, /^## Zuordnung PR → Branch/);
  assert.match(md, /gh pr list --json headRefName/);
  assert.match(md, /\| Nr \| erwartet \| ermittelt \| Quelle \| Ergebnis \|/);
  assert.match(md, /\| #11 \| `feat\/red-morph-bottom-dock` \| `agent\/redfit-02-red-morph-ui` \| gh pr list \(headRefName\) \| korrigiert \(erwartet feat\/red-morph-bottom-dock, ist agent\/redfit-02-red-morph-ui\) \|/);
  assert.match(md, /\| #17 \| unbekannt \| `integration\/red-fit-opengym-iphone-20261110` \| gh pr list \(headRefName\) \| ergänzt \(vorher unbekannt\) \|/);
  assert.match(md, /\| #12 \| `agent\/redfit-01` \| `agent\/redfit-01-opengym-training` \| gh pr list \(headRefName\) \| bestätigt \|/);
  assert.match(md, /Summe: 5 bestätigt, 1 korrigiert \(#11\), 2 ergänzt, 0 nicht bestimmbar\./);
  // Branch mode: note is shown inline, source «–» when nothing was determined.
  const fallbackRows = compareMapping([{ number: 20, branch: null, branchNote: "ohne gh kein PR-Titel" }], { 20: null });
  const fb = renderMappingSection({ source: "Besitzerliste", mode: "branches", rows: fallbackRows }).join("\n");
  assert.match(fb, /ohne gh über Commit-Titel/);
  assert.match(fb, /\| #20 \| unbekannt \| – \| – \| nicht bestimmbar — ohne gh kein PR-Titel \|/);
});

test("parseDiffStat splits git diff --stat into per-file lines and summary", () => {
  const out = [
    " src/a.ts                 |  4 ++--",
    " src/services/storage/db.ts | 12 ++++++++++--",
    " public/icon.png           | Bin 0 -> 1234 bytes",
    " 3 files changed, 14 insertions(+), 4 deletions(-)",
    "",
  ].join("\n");
  const r = parseDiffStat(out);
  assert.equal(r.statLines.length, 3);
  assert.match(r.statLines[0], /^src\/a\.ts\s+\|\s+4 \+\+--$/);
  assert.match(r.statLines[2], /Bin 0 -> 1234 bytes/);
  assert.deepEqual(r.shortstat, { files: 3, insertions: 14, deletions: 4 });
  assert.deepEqual(parseDiffStat(""), { statLines: [], shortstat: { files: 0, insertions: 0, deletions: 0 } });
  // No summary line (should not happen, but never crash or miscount)
  const noSummary = parseDiffStat(" src/a.ts | 1 +\n");
  assert.deepEqual(noSummary.statLines, ["src/a.ts | 1 +"]);
  assert.equal(noSummary.shortstat.files, 0);
});

test("gitSupportsWriteTree needs git 2.38 or newer", () => {
  assert.equal(gitSupportsWriteTree("git version 2.47.1.windows.1"), true);
  assert.equal(gitSupportsWriteTree("git version 2.38.0"), true);
  assert.equal(gitSupportsWriteTree("git version 2.37.3"), false);
  assert.equal(gitSupportsWriteTree("git version 3.0.0"), true);
  assert.equal(gitSupportsWriteTree(""), false);
  assert.equal(gitSupportsWriteTree(undefined), false);
});

test("overlappingFiles returns PR files that main also changed since merge-base", () => {
  assert.deepEqual(overlappingFiles(["src/a.ts", "src/b.ts", "docs/x.md"], ["src/b.ts", "README.md"]), ["src/b.ts"]);
  assert.deepEqual(overlappingFiles(["src/a.ts"], []), []);
  assert.deepEqual(overlappingFiles([], ["src/a.ts"]), []);
});

test("buildColumn prefers own run, then foreign measurement with source, then honest skip reason", () => {
  const known = { source: "Messung Besitzer 2026-12-29", builds: { "feat/x": "alles grün, 262 Tests" } };
  assert.equal(buildColumn({ branch: "feat/x", buildSkipReason: "--no-build" }, known),
    "alles grün, 262 Tests (Messung Besitzer 2026-12-29)");
  assert.equal(buildColumn({ branch: "feat/y", buildSkipReason: "--no-build" }, known), "nicht geprüft (--no-build)");
  assert.equal(buildColumn({ branch: "feat/y", buildSkipReason: "kein src/" }, null), "nicht geprüft (kein src/)");
  assert.equal(buildColumn({ branch: "feat/y", buildSkipReason: "nicht in --only" }, null), "nicht geprüft (nicht in --only)");
  assert.equal(buildColumn({ branch: "feat/y" }, null), "–");
  assert.equal(buildColumn({ branch: "feat/x", verify: { status: "passed", stages: { typecheck: "passed" } } }, known),
    "typecheck ✓, lint –, tests –, build –");
});

test("verifySummary: timeout and failed npm ci are «nicht geprüft», never ✗ or Fehler", () => {
  const timeout = verifySummary({ status: "timeout", timeoutMin: 5, durationMs: 301_000, stages: {} });
  assert.equal(timeout, "nicht geprüft (Zeitlimit 5 min, abgebrochen nach 5,0 min)");
  assert.doesNotMatch(timeout, /✗|Fehler/);
  assert.equal(verifySummary({ status: "install-failed", stages: { install: "failed" } }),
    "nicht geprüft (npm ci fehlgeschlagen)");
  // Real tool errors stay visible.
  assert.equal(verifySummary({ status: "checkout-failed", stages: {} }), "Fehler: checkout-failed");
  // Full run: stages · duration · install mode · branch-head reminder for --only builds.
  const full = verifySummary({
    status: "passed", durationMs: 192_000, install: "root node_modules verlinkt", selection: "--only",
    stages: { install: "skipped", typecheck: "passed", lint: "passed", tests: "passed", build: "passed" },
  });
  assert.equal(full, "typecheck ✓, lint ✓, tests ✓, build ✓ · 3,2 min · root node_modules verlinkt · Branch-Head gebaut, nicht nur Teil-Dateien");
  const auto = verifySummary({ status: "failed", durationMs: 40_000, install: "npm ci", selection: "auto",
    stages: { typecheck: "passed", lint: "failed" } });
  assert.equal(auto, "typecheck ✓, lint ✗, tests –, build – · 40 s · npm ci");
  assert.equal(verifySummary(undefined), "nicht gebaut");
});

test("formatDuration prints seconds below a minute, else minutes with comma", () => {
  assert.equal(formatDuration(0), "0 s");
  assert.equal(formatDuration(42_000), "42 s");
  assert.equal(formatDuration(192_000), "3,2 min");
  assert.equal(formatDuration(NaN), "0 s");
});

test("parseOnly and matchesOnly accept numbers, #numbers and branch names", () => {
  assert.deepEqual(parseOnly("18, #11,20"), ["18", "11", "20"]);
  assert.deepEqual(parseOnly("feat/x,,"), ["feat/x"]);
  assert.deepEqual(parseOnly(""), []);
  const item = { number: 18, branch: "feat/red-id-home-web" };
  assert.equal(matchesOnly(item, ["18"]), true);
  assert.equal(matchesOnly(item, ["feat/red-id-home-web"]), true);
  assert.equal(matchesOnly(item, ["origin/feat/red-id-home-web"]), true);
  assert.equal(matchesOnly(item, ["11", "20"]), false);
  assert.equal(matchesOnly(item, null), false);
});

test("shouldBuild: --only overrides «kein src/» and Sammel-PR, never Konflikt or missing branch", () => {
  const ok = { missing: false, commits: [{}], conflict: false, classification: classifyFiles(["src/a.ts"]), containedIn: [] };
  const auto = { maxBuild: 20, only: null };
  const only = { maxBuild: 20, only: ["18", "11", "20"] };
  // Default mode
  assert.deepEqual(shouldBuild({ ...ok, number: 18 }, auto), { build: true, selection: "auto" });
  assert.equal(shouldBuild({ ...ok, number: 20, classification: classifyFiles(["package.json"]) }, auto).reason, "kein src/");
  assert.equal(shouldBuild({ ...ok, number: 18, containedIn: [17] }, auto).reason, "in #17 enthalten");
  assert.equal(shouldBuild({ ...ok, number: 18 }, auto, 20).reason, "max-build erreicht");
  // --only: package.json-only PR #20 and PRs contained in #17 are built on request
  assert.deepEqual(shouldBuild({ ...ok, number: 20, classification: classifyFiles(["package.json", ".gitattributes"]) }, only),
    { build: true, selection: "--only" });
  assert.deepEqual(shouldBuild({ ...ok, number: 18, containedIn: [17] }, only), { build: true, selection: "--only" });
  assert.equal(shouldBuild({ ...ok, number: 17 }, only).reason, "nicht in --only");
  assert.equal(shouldBuild({ ...ok, number: 11, branch: "agent/x" }, { maxBuild: 20, only: ["agent/x"] }).build, true);
  // Hard stops win in both modes
  assert.equal(shouldBuild({ ...ok, number: 18, conflict: true }, only).reason, "Konflikt");
  assert.match(shouldBuild({ ...ok, number: 18, conflict: null, conflictNote: "merge-tree exit 128" }, only).reason, /^Konflikt unbekannt: merge-tree exit 128/);
  assert.equal(shouldBuild({ ...ok, number: 18, missing: true }, only).reason, "Branch fehlt");
  assert.equal(shouldBuild({ ...ok, number: 18, commits: [] }, only).reason, "keine eigenen Commits");
  assert.equal(shouldBuild({ ...ok, number: 18 }, only, 20).reason, "max-build erreicht");
});

test("SPARSE_DIRS is the cone from the Auftrag and never contains vendor", () => {
  assert.deepEqual(SPARSE_DIRS, ["src", "public", "tools"]);
});

test("conflictColumn distinguishes merge-tree result, fallback and unknown", () => {
  assert.equal(conflictColumn({ missing: false, conflict: false, conflictFiles: [] }), "nein");
  assert.equal(conflictColumn({ missing: false, conflict: true, conflictFiles: ["a", "b"] }), "JA (2)");
  assert.equal(conflictColumn({ missing: true }), "Branch fehlt");
  assert.equal(conflictColumn({ missing: false, conflict: null, conflictFiles: [], conflictNote: "merge-tree exit 128: x" }),
    "unbekannt (merge-tree exit 128: x)");
  assert.equal(conflictColumn({ missing: false, conflict: null, conflictMode: "fallback", conflictFiles: ["src/a.ts"] }),
    "möglicher Konflikt (1 gemeinsame Dateien, Fallback)");
  assert.equal(conflictColumn({ missing: false, conflict: null, conflictMode: "fallback", conflictFiles: [] }),
    "keiner erkennbar (Fallback merge-base, kein merge-tree)");
});

test("classifyFiles flags src, storage, migrations, vendor, package and gitattributes", () => {
  const c = classifyFiles([
    "src/features/x.tsx",
    "src/services/storage/database.ts",
    "vendor/opengym-upstream/a.js",
    "package-lock.json",
    ".gitattributes",
  ]);
  assert.deepEqual(c, {
    src: true, storage: true, vendor: true, packageFiles: true,
    gitattributes: true, workflows: false, docsOnly: false,
  });
  assert.equal(classifyFiles(["src/services/migrations/v3.ts"]).storage, true);
  assert.equal(classifyFiles(["src/features/a.ts"]).storage, false);
  assert.equal(classifyFiles(["docs/a.md", "README.md"]).docsOnly, true);
  assert.equal(classifyFiles([]).src, false);
});

test("parseShortstat reads git --shortstat output", () => {
  assert.deepEqual(parseShortstat(" 3 files changed, 10 insertions(+), 2 deletions(-)\n"),
    { files: 3, insertions: 10, deletions: 2 });
  assert.deepEqual(parseShortstat(" 1 file changed, 1 insertion(+)"),
    { files: 1, insertions: 1, deletions: 0 });
  assert.deepEqual(parseShortstat(""), { files: 0, insertions: 0, deletions: 0 });
});

test("parseMergeTreeConflicts returns only the conflicted paths", () => {
  const out = [
    "4a2f7c1e5b9d8e3f0a1b2c3d4e5f6a7b8c9d0e1f",
    "src/app/AppShell.tsx",
    "src/styles/tokens.css",
    "",
    "Auto-merging src/app/AppShell.tsx",
    "CONFLICT (content): Merge conflict in src/app/AppShell.tsx",
  ].join("\n");
  assert.deepEqual(parseMergeTreeConflicts(out), ["src/app/AppShell.tsx", "src/styles/tokens.css"]);
  assert.deepEqual(parseMergeTreeConflicts("abc\n"), []);
});

test("interpretMergeTree keeps the reason when git exits with neither 0 nor 1", () => {
  assert.deepEqual(interpretMergeTree({ status: 0, stdout: "abc\n", stderr: "" }),
    { conflict: false, conflictFiles: [], note: "" });
  assert.deepEqual(interpretMergeTree({ status: 1, stdout: "abc\nsrc/a.ts\n\nCONFLICT", stderr: "" }),
    { conflict: true, conflictFiles: ["src/a.ts"], note: "" });
  const missing = interpretMergeTree({ status: 128, stdout: "",
    stderr: "fatal: could not resolve 'origin/gone'\nmore" });
  assert.equal(missing.conflict, null);
  assert.deepEqual(missing.conflictFiles, []);
  assert.equal(missing.note, "merge-tree exit 128: fatal: could not resolve 'origin/gone'");
  const oldGit = interpretMergeTree({ status: 129, stdout: "usage: git merge-tree <base> <branch1> <branch2>", stderr: "" });
  assert.match(oldGit.note, /merge-tree exit 129: usage/);
  const notStartable = interpretMergeTree({ status: -1, stdout: "", stderr: "", error: new Error("ENOENT") });
  assert.equal(notStartable.conflict, null);
  assert.match(notStartable.note, /nicht startbar: ENOENT/);
  assert.equal(interpretMergeTree(undefined).note, "merge-tree nicht ausgeführt");
});

test("ageInDays rounds to whole days and tolerates bad input", () => {
  const now = new Date("2026-12-29T12:00:00Z");
  assert.equal(ageInDays("2026-12-19T12:00:00Z", now), 10);
  assert.equal(ageInDays("not a date", now), null);
  assert.equal(ageInDays(undefined, now), null);
});

test("parseArgs handles flags and rejects unknown ones", () => {
  const opts = parseArgs(["--no-fetch", "--no-build", "--base", "origin/main", "--max-build", "3"]);
  assert.equal(opts.fetch, false);
  assert.equal(opts.build, false);
  assert.equal(opts.buildBase, true);
  assert.equal(opts.maxBuild, 3);
  assert.equal(opts.check, false);
  assert.equal(parseArgs(["--check"]).check, true);
  assert.equal(opts.only, null);
  assert.equal(opts.buildTimeoutMin, 5);
  assert.throws(() => parseArgs(["--merge"]), /Unknown argument/);
});

test("parseArgs: --only and --build-timeout", () => {
  const opts = parseArgs(["--no-build-base", "--only", "18,#11,20", "--build-timeout", "8"]);
  assert.deepEqual(opts.only, ["18", "11", "20"]);
  assert.equal(opts.buildTimeoutMin, 8);
  assert.equal(opts.buildBase, false);
  assert.deepEqual(parseArgs(["--only", "feat/red-id-home-web"]).only, ["feat/red-id-home-web"]);
  assert.throws(() => parseArgs(["--only"]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--only", ","]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--build-timeout", "0"]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--build-timeout", "x"]), /^Error: Usage:/);
});

test("parseArgs reports usage when a flag value is missing", () => {
  assert.throws(() => parseArgs(["--out"]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--base"]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--out", "--no-fetch"]), /^Error: Usage:/);
  assert.throws(() => parseArgs(["--max-build", "abc"]), /^Error: Usage:/);
  assert.match(parseArgs(["--out", "x/y.md"]).out.replace(/\\/g, "/"), /x\/y\.md$/);
});

test("isOwnWorktreePath ignores casing on Windows but not on Linux", () => {
  const dir = "C:\\Users\\redur\\Red-Fit\\artifacts\\pr-worktrees";
  assert.equal(isOwnWorktreePath("C:/users/REDUR/red-fit/artifacts/pr-worktrees/pr-11", dir, "win32"), true);
  assert.equal(isOwnWorktreePath("C:/Users/redur/Red-Fit/artifacts/pr-worktrees-old/x", dir, "win32"), false);
  assert.equal(isOwnWorktreePath("C:/Users/redur/Red-Fit", dir, "win32"), false);
  assert.equal(isOwnWorktreePath("/home/red/fit/artifacts/pr-worktrees/base", "/home/red/fit/artifacts/pr-worktrees", "linux"), true);
  assert.equal(isOwnWorktreePath("/home/red/fit/artifacts/PR-Worktrees/base", "/home/red/fit/artifacts/pr-worktrees", "linux"), false);
});

function sampleData(mode) {
  return {
    mode,
    base: "origin/main",
    baseHead: "0154d7b5aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
    generatedAt: "2026-12-29T10:00:00.000Z",
    baseVerify: { status: "passed", install: "npm ci",
      stages: { typecheck: "passed", lint: "passed", tests: "passed", build: "passed" } },
    log: ["fetch ok"],
    opts: { out: "C:/x/.red-loop-anhang/pr-rohliste.md", maxFiles: 80 },
    items: [{
      number: 11, branch: "feat/a", title: "Feature | A", isDraft: false, url: "", author: "red",
      ref: "origin/feat/a", head: "abc", missing: false,
      commits: [{ sha: "abcdef0123456789", date: "2026-12-20T00:00:00Z", subject: "x" }],
      files: ["src/a.ts"], shortstat: { files: 1, insertions: 2, deletions: 0 },
      statLines: ["src/a.ts | 2 ++"],
      classification: classifyFiles(["src/a.ts"]), conflict: false, conflictFiles: [],
      firstCommitDate: "2026-12-20T00:00:00Z", lastCommitDate: "2026-12-20T00:00:00Z",
      ageDays: 9, behindBase: 2, containedIn: [], githubMergeable: "MERGEABLE", githubMergeState: "CLEAN",
      verify: { status: "failed", install: "root node_modules verlinkt",
        stages: { typecheck: "passed", lint: "failed" } },
    }, {
      number: 12, branch: "fix/b", title: "Fix B", isDraft: true, url: "", author: "",
      ref: "origin/fix/b", missing: true, commits: [], files: [],
      shortstat: { files: 0, insertions: 0, deletions: 0 },
      classification: classifyFiles([]), conflict: null, conflictFiles: [], containedIn: [],
      buildSkipReason: "Branch fehlt",
    }, {
      number: 13, branch: "feat/c", title: "Feature C", isDraft: false, url: "", author: "",
      ref: "origin/feat/c", head: "def", missing: false,
      commits: [{ sha: "0123456789abcdef", date: "2026-12-21T00:00:00Z", subject: "y" }],
      files: ["src/c.ts"], shortstat: { files: 1, insertions: 1, deletions: 1 },
      classification: classifyFiles(["src/c.ts"]), conflict: null, conflictFiles: [],
      conflictNote: "merge-tree exit 128: fatal: could not resolve 'origin/feat/c'",
      firstCommitDate: "2026-12-21T00:00:00Z", lastCommitDate: "2026-12-21T00:00:00Z",
      ageDays: 8, behindBase: 0, containedIn: [],
      buildSkipReason: "Konflikt unbekannt: merge-tree exit 128: fatal: could not resolve 'origin/feat/c'",
    }],
  };
}

test("renderMarkdown marks PR vs branch mode and escapes table pipes", () => {
  const pr = renderMarkdown(sampleData("pr"));
  assert.match(pr, /GitHub-PR-Liste/);
  assert.match(pr, /Feature \\\| A/);
  assert.match(pr, /typecheck ✓, lint ✗, tests –, build –/);
  assert.match(pr, /Branch fehlt/);
  assert.match(pr, /\| unbekannt \(merge-tree exit 128: fatal: could not resolve 'origin\/feat\/c'\) \|/);
  assert.match(pr, /Konflikt \(merge-tree\): unbekannt — merge-tree exit 128/);
  assert.doesNotMatch(pr, /\| unbekannt \|/);
  // Per-file stat lines from `git diff --stat` appear in the details block.
  assert.match(pr, /`git diff --stat origin\/main\.\.\.origin\/feat\/a` \(1 Dateien, \+2\/−0\):/);
  assert.match(pr, /\n  src\/a\.ts \| 2 \+\+\n/);
  // Item #13 has no statLines: no empty stat block is rendered for it.
  assert.doesNotMatch(pr, /git diff --stat origin\/main\.\.\.origin\/feat\/c/);
  const br = renderMarkdown(sampleData("branches"));
  assert.match(br, /Branch-Liste statt PR-Liste/);
});

test("renderMarkdown shows fallback conflicts and foreign build measurements honestly", () => {
  const data = sampleData("pr");
  data.knownBuilds = { source: "Messung Besitzer 2026-12-29", builds: { "feat/c": "alles grün, 263 Tests" } };
  data.items[2].conflictMode = "fallback";
  data.items[2].conflictFiles = ["src/c.ts"];
  data.items[2].conflictNote = "möglicher Konflikt: 1 Dateien auch auf main geändert (Fallback merge-base abcdef01, merge-tree fehlt)";
  data.items[2].buildSkipReason = "--no-build";
  data.items[0].verify = undefined;
  data.items[0].buildSkipReason = "--no-build";
  const md = renderMarkdown(data);
  assert.match(md, /\| möglicher Konflikt \(1 gemeinsame Dateien, Fallback\) \|/);
  assert.match(md, /Gemeinsam geänderte Dateien: `src\/c.ts`/);
  assert.match(md, /\| alles grün, 263 Tests \(Messung Besitzer 2026-12-29\) \|/);
  assert.match(md, /\| nicht geprüft \(--no-build\) \|/);
  assert.match(md, /Messwert: alles grün, 263 Tests/);
  assert.doesNotMatch(md, /\| --no-build \|/);
});

test("renderMarkdown shows timeout as «nicht geprüft» and the branch-head hint for --only builds", () => {
  const data = sampleData("pr");
  data.opts.only = ["11", "13"];
  data.items[0].verify = { status: "passed", durationMs: 125_000, install: "root node_modules verlinkt", selection: "--only",
    stages: { install: "skipped", typecheck: "passed", lint: "passed", tests: "passed", build: "passed" } };
  data.items[2].conflict = false;
  data.items[2].buildSkipReason = undefined;
  data.items[2].verify = { status: "timeout", timeoutMin: 5, durationMs: 300_500, install: "npm ci", selection: "--only", stages: {},
    note: "Zeitlimit 5 min erreicht nach 5,0 min" };
  const md = renderMarkdown(data);
  assert.match(md, /\| typecheck ✓, lint ✓, tests ✓, build ✓ · 2,1 min · root node_modules verlinkt · Branch-Head gebaut, nicht nur Teil-Dateien \|/);
  assert.match(md, /\| nicht geprüft \(Zeitlimit 5 min, abgebrochen nach 5,0 min\) \|/);
  assert.match(md, /geprüft wurde der komplette Branch-Head/);
  assert.doesNotMatch(md, /Fehler: timeout/);
});

test("renderMarkdown and renderStatusBlock carry the mapping section and summary line", () => {
  const plain = renderMarkdown(sampleData("pr"));
  assert.doesNotMatch(plain, /Zuordnung PR → Branch/);
  const data = sampleData("pr");
  data.mapping = { source: "Besitzerliste 2026-12-29", mode: "pr", rows: compareMapping(MEASURED_ITEMS, DEFAULT_EXPECTED_MAPPING.expected) };
  const md = renderMarkdown(data);
  assert.match(md, /## Übersicht[\s\S]*## Zuordnung PR → Branch[\s\S]*## Details je PR\/Branch/);
  assert.match(md, /\| #20 \| unbekannt \| `claude\/fuenfzig` \| gh pr list \(headRefName\) \| ergänzt \(vorher unbekannt\) \|/);
  const block = renderStatusBlock(data);
  assert.match(block, /- \*\*Zuordnung PR → Branch \(Besitzerliste 2026-12-29, gh headRefName\):\*\* 5 bestätigt, 1 korrigiert \(#11\), 2 ergänzt, 0 nicht bestimmbar\. #11 → `agent\/redfit-02-red-morph-ui` \(korrigiert \(erwartet feat\/red-morph-bottom-dock, ist agent\/redfit-02-red-morph-ui\)\); #17 → `integration\/red-fit-opengym-iphone-20261110` \(ergänzt \(vorher unbekannt\)\); #20 → `claude\/fuenfzig` \(ergänzt \(vorher unbekannt\)\)\./);
  assert.doesNotMatch(renderStatusBlock(sampleData("pr")), /Zuordnung PR → Branch/);
});

test("renderStatusBlock summarises counts without merging anything", () => {
  const block = renderStatusBlock(sampleData("pr"));
  assert.match(block, /^\n## 2026-12-29 — PR-Rohliste/);
  assert.match(block, /Root-PWA auf main:\*\* passed/);
  assert.match(block, /1 geprüft, 0 nicht geprüft/);
  assert.match(block, /- #11 · `feat\/a` · typecheck ✓, lint ✗, tests –, build – · 0 s · root node_modules verlinkt/);
  assert.match(block, /Nicht gebaut:\*\* #12 \(Branch fehlt\), #13 \(Konflikt unbekannt/);
  assert.match(block, /nichts gemergt/);
  assert.doesNotMatch(block, /Auswahl:/);
});

test("renderStatusBlock lists --only selection, per-PR check lines, timeout and npm-ci as «nicht geprüft»", () => {
  const data = sampleData("pr");
  data.opts.only = ["11", "13", "20"];
  data.opts.buildTimeoutMin = 5;
  data.items[0].verify = { status: "passed", durationMs: 125_000, install: "root node_modules verlinkt", selection: "--only",
    stages: { install: "skipped", typecheck: "passed", lint: "passed", tests: "passed", build: "passed" } };
  data.items[2].conflict = false;
  data.items[2].buildSkipReason = undefined;
  data.items[2].verify = { status: "timeout", timeoutMin: 5, durationMs: 300_500, install: "npm ci", selection: "--only", stages: {},
    note: "Zeitlimit 5 min erreicht nach 5,0 min; auf Windows laufen npm-Kindprozesse evtl. weiter" };
  data.items.push({
    number: 20, branch: "claude/fuenfzig", title: "fuenfzig", isDraft: false, url: "", author: "",
    ref: "origin/claude/fuenfzig", head: "fff", missing: false, commits: [{ sha: "f", date: "2026-12-22T00:00:00Z", subject: "z" }],
    files: ["package.json"], shortstat: { files: 1, insertions: 1, deletions: 0 },
    classification: classifyFiles(["package.json"]), conflict: false, conflictFiles: [], containedIn: [],
    verify: { status: "install-failed", durationMs: 20_000, install: "npm ci", selection: "--only", stages: { install: "failed" } },
  });
  const block = renderStatusBlock(data);
  assert.match(block, /Auswahl:\*\* `--only 11,13,20`/);
  assert.match(block, /Zeitlimit 5 min je PR\):\*\* 1 geprüft, 2 nicht geprüft/);
  assert.match(block, /- #11 · `feat\/a` · typecheck ✓, lint ✓, tests ✓, build ✓ · 2,1 min · root node_modules verlinkt/);
  assert.match(block, /- #13 · `feat\/c` · nicht geprüft \(Zeitlimit 5 min, abgebrochen nach 5,0 min\) · Zeitlimit 5 min erreicht/);
  assert.match(block, /- #20 · `claude\/fuenfzig` · nicht geprüft \(npm ci fehlgeschlagen\)/);
  assert.match(block, /Zeitlimit-Hinweis:\*\* spawnSync/);
  assert.match(block, /Nicht gebaut:\*\* #12 \(Branch fehlt\)/);
  assert.match(block, /Spalte «Build», übertragen/);
  assert.doesNotMatch(block, /Fehler: timeout|Fehler: install-failed/);
});
