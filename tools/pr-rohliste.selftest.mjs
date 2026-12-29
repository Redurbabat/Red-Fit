#!/usr/bin/env node
/** No-dependency tests for the pure helpers of tools/pr-rohliste.mjs (no git/gh needed). */
import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ageInDays, buildColumn, classifyFiles, conflictColumn, gitSupportsWriteTree, interpretMergeTree,
  isOwnWorktreePath, overlappingFiles, parseArgs, parseDiffStat, parseMergeTreeConflicts, parseShortstat,
  renderMarkdown, renderStatusBlock,
} from "./pr-rohliste.mjs";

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
  assert.equal(buildColumn({ branch: "feat/y", buildSkipReason: "kein src/" }, null), "kein src/");
  assert.equal(buildColumn({ branch: "feat/y" }, null), "–");
  assert.equal(buildColumn({ branch: "feat/x", verify: { status: "passed", stages: { typecheck: "passed" } } }, known),
    "typecheck ✓, lint –, tests –, build –");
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
  assert.throws(() => parseArgs(["--merge"]), /Unknown argument/);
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

test("renderStatusBlock summarises counts without merging anything", () => {
  const block = renderStatusBlock(sampleData("pr"));
  assert.match(block, /^\n## 2026-12-29 — PR-Rohliste/);
  assert.match(block, /Root-PWA auf main:\*\* passed/);
  assert.match(block, /#11 failed/);
  assert.match(block, /nichts gemergt/);
});
