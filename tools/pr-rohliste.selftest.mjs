#!/usr/bin/env node
/** No-dependency tests for the pure helpers of tools/pr-rohliste.mjs (no git/gh needed). */
import assert from "node:assert/strict";
import { test } from "node:test";
import {
  ageInDays, classifyFiles, parseArgs, parseMergeTreeConflicts, parseShortstat,
  renderMarkdown, renderStatusBlock,
} from "./pr-rohliste.mjs";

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
  assert.throws(() => parseArgs(["--merge"]), /Unknown argument/);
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
    }],
  };
}

test("renderMarkdown marks PR vs branch mode and escapes table pipes", () => {
  const pr = renderMarkdown(sampleData("pr"));
  assert.match(pr, /GitHub-PR-Liste/);
  assert.match(pr, /Feature \\\| A/);
  assert.match(pr, /typecheck ✓, lint ✗, tests –, build –/);
  assert.match(pr, /Branch fehlt/);
  const br = renderMarkdown(sampleData("branches"));
  assert.match(br, /Branch-Liste statt PR-Liste/);
});

test("renderStatusBlock summarises counts without merging anything", () => {
  const block = renderStatusBlock(sampleData("pr"));
  assert.match(block, /^\n## 2026-12-29 — PR-Rohliste/);
  assert.match(block, /Root-PWA auf main:\*\* passed/);
  assert.match(block, /#11 failed/);
  assert.match(block, /nichts gemergt/);
});
