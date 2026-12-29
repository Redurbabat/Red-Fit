/** Dependency-free checks for the pure helpers of tools/pr-abgleich-rote-tests.mjs.
 * Run: node --test tools/pr-abgleich-rote-tests.selftest.mjs
 * (also discovered by tools/offline-regressions.mjs). No git, no vitest, no network.
 */
import { test } from "node:test";
import assert from "node:assert/strict";
import { existsSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import {
  cell,
  classifyCase,
  diffFilesFor,
  diffHasEslintDisable,
  diffScripts,
  isTestRelevantPath,
  newDependencies,
  parseArgs,
  parseVitestJson,
  relevantFilesFor,
  removeStaleFile,
  renderMarkdown,
  scriptsRunningVitest,
  sourceFileFor,
  TEST_INFRA_FILES,
} from "./pr-abgleich-rote-tests.mjs";

const repoRoot = "C:/repo";

const vitestJson = {
  numTotalTests: 8,
  numPassedTests: 6,
  numFailedTests: 2,
  numTotalTestSuites: 2,
  testResults: [
    {
      name: "C:/repo/src/services/backup/photoBackupService.test.ts",
      status: "failed",
      assertionResults: [
        { status: "passed", title: "round-trips", fullName: "opt-in sensitive photo backup round-trips" },
        {
          status: "failed",
          title: "exports photo bytes",
          fullName: "opt-in sensitive photo backup exports photo bytes",
          failureMessages: ["TypeError: asset.blob.arrayBuffer is not a function\n    at collectPhotoBackup"],
        },
      ],
    },
    {
      name: "C:/repo/src/broken.test.ts",
      status: "failed",
      message: "Error: Failed to load url ./missing\nstack",
      assertionResults: [],
    },
  ],
};

test("parseArgs: defaults, flags, and missing values", () => {
  const d = parseArgs([]);
  assert.equal(d.pr, 20);
  assert.equal(d.branch, "claude/fuenfzig");
  assert.equal(d.fetch, true);
  assert.equal(d.runTests, true);
  const a = parseArgs(["--pr", "18", "--branch", "x/y", "--no-fetch", "--skip-test", "--test-timeout", "3"]);
  assert.equal(a.pr, 18);
  assert.equal(a.branch, "x/y");
  assert.equal(a.fetch, false);
  assert.equal(a.runTests, false);
  assert.equal(a.testTimeoutMin, 3);
  assert.throws(() => parseArgs(["--branch"]), /Usage/);
  assert.throws(() => parseArgs(["--branch", "--no-fetch"]), /Usage/);
  assert.throws(() => parseArgs(["--pr", "zwanzig"]), /Usage/);
  assert.throws(() => parseArgs(["--merge"]), /Usage/);
});

test("parseVitestJson: red cases come from the JSON with repo path, title and first error line", () => {
  const r = parseVitestJson(vitestJson, repoRoot);
  assert.equal(r.total, 8);
  assert.equal(r.passed, 6);
  assert.equal(r.failed, 2);
  assert.equal(r.red.length, 2);
  assert.deepEqual(r.red[0], {
    file: "src/services/backup/photoBackupService.test.ts",
    title: "opt-in sensitive photo backup exports photo bytes",
    error: "TypeError: asset.blob.arrayBuffer is not a function",
  });
  // A file that could not even be collected is reported, not silently dropped.
  assert.equal(r.red[1].file, "src/broken.test.ts");
  assert.equal(r.red[1].title, "(Datei nicht ladbar)");
  assert.match(r.red[1].error, /Failed to load url/);
  // String input is accepted too.
  assert.equal(parseVitestJson(JSON.stringify(vitestJson), repoRoot).red.length, 2);
});

test("sourceFileFor and relevantFilesFor: test → source, plus test infrastructure", () => {
  assert.equal(sourceFileFor("src/a/b.test.ts"), "src/a/b.ts");
  assert.equal(sourceFileFor("src/a/B.spec.tsx"), "src/a/B.tsx");
  assert.equal(sourceFileFor("src/a/b.ts"), null);
  const files = relevantFilesFor([{ file: "src/services/backup/photoBackupService.test.ts" }]);
  assert.ok(files.includes("src/services/backup/photoBackupService.test.ts"));
  assert.ok(files.includes("src/services/backup/photoBackupService.ts"));
  for (const infra of TEST_INFRA_FILES) assert.ok(files.includes(infra), infra);
  assert.deepEqual(files, [...files].sort());
});

test("diffFilesFor: like relevantFilesFor but without package.json (it bundles, never fixes)", () => {
  const red = [{ file: "src/services/backup/photoBackupService.test.ts" }];
  const d = diffFilesFor(red);
  assert.ok(!d.includes("package.json"), "package.json must not inflate the diff line count");
  assert.deepEqual(d, relevantFilesFor(red).filter((f) => f !== "package.json"));
  assert.ok(d.includes("vitest.setup.ts"));
  assert.ok(d.includes("vite.config.ts"));
  assert.ok(d.includes("src/services/backup/photoBackupService.ts"));
  // No red cases → only the infra files that can really fix something.
  assert.deepEqual(diffFilesFor([]), ["vite.config.ts", "vitest.setup.ts"]);
});

test("isTestRelevantPath: src/, setup, config, package.json count; docs and tools do not", () => {
  assert.equal(isTestRelevantPath("src/foo.ts"), true);
  assert.equal(isTestRelevantPath("src/services/backup/photoBackupService.ts"), true);
  assert.equal(isTestRelevantPath("vitest.setup.ts"), true);
  assert.equal(isTestRelevantPath("vite.config.ts"), true);
  assert.equal(isTestRelevantPath("package.json"), true);
  assert.equal(isTestRelevantPath("obsidian/08-STATUS-UND-TESTS.md"), false);
  assert.equal(isTestRelevantPath("tools/pr-abgleich-rote-tests.mjs"), false);
  assert.equal(isTestRelevantPath("srcx/foo.ts"), false);
});

test("removeStaleFile: deletes a report from an earlier run, tolerates a missing one", () => {
  const dir = mkdtempSync(join(tmpdir(), "pr-abgleich-"));
  try {
    const stale = join(dir, "vitest-rote-tests.json");
    writeFileSync(stale, JSON.stringify({ numFailedTests: 99 }), "utf8");
    assert.equal(removeStaleFile(stale), true);
    assert.equal(existsSync(stale), false, "a crashed vitest must not read the previous run's numbers");
    assert.equal(removeStaleFile(stale), false, "missing file is not an error");
    assert.equal(removeStaleFile(join(dir, "never-there", "x.json")), false);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test("cell: escapes pipes and flattens line breaks for Markdown tables", () => {
  assert.equal(cell("a | b"), "a \\| b");
  assert.equal(cell("zeile1\nzeile2"), "zeile1 zeile2");
  assert.equal(cell("crlf\r\nx"), "crlf x");
  assert.equal(cell(undefined), "");
  assert.equal(cell(null), "");
  assert.equal(cell("plain"), "plain");
});

test("scriptsRunningVitest: detects vitest directly and via npm run test, ignores test:foo", () => {
  const pkg = JSON.stringify({
    scripts: {
      test: "vitest run",
      "test:selftests": "node --test tools/a.selftest.mjs tools/b.selftest.mjs",
      "test:all": "npm run test:selftests && npm run test",
      "test:native-icons": "node --test tools/native-icons.selftest.mjs",
    },
    devDependencies: { vitest: "^3.2.4" },
  });
  const r = scriptsRunningVitest(pkg);
  assert.deepEqual(r.vitestScripts, ["test", "test:all"]);
  assert.equal(scriptsRunningVitest("{ not json").parseError, true);
});

test("diffScripts and newDependencies: added, changed, removed; new or bumped deps", () => {
  const before = { scripts: { test: "vitest run", lint: "eslint ." }, devDeps: { vitest: "^3" }, deps: {} };
  const after = { scripts: { test: "vitest run", "test:selftests": "node --test x" }, devDeps: { vitest: "^3", tsx: "^4" }, deps: {} };
  assert.deepEqual(diffScripts(before.scripts, after.scripts), { added: ["test:selftests"], removed: ["lint"], changed: [] });
  assert.deepEqual(newDependencies(before, after), ["tsx"]);
  assert.deepEqual(newDependencies(before, { ...after, devDeps: { vitest: "^4" } }), ["vitest"]);
});

test("classifyCase: untouched → lässt rot; untouched + vitest script → bündelt nur; touched → möglich", () => {
  const red = { file: "src/services/backup/photoBackupService.test.ts", title: "t" };
  const untouched = classifyCase(red, [".gitattributes", "package.json"], false);
  assert.equal(untouched.fixes, "nein");
  assert.equal(untouched.bundles, "nein");
  assert.equal(untouched.leavesRed, "ja");

  const bundled = classifyCase(red, [".gitattributes", "package.json"], true);
  assert.equal(bundled.fixes, "nein");
  assert.equal(bundled.bundles, "ja");
  assert.equal(bundled.leavesRed, "ja", "running a red test is not fixing it");

  const viaSetup = classifyCase(red, ["vitest.setup.ts"], false);
  assert.equal(viaSetup.fixes, "möglich");
  assert.equal(viaSetup.leavesRed, "offen");
  assert.match(viaSetup.reason, /vitest\.setup\.ts/);

  const viaSource = classifyCase(red, ["src/services/backup/photoBackupService.ts"], false);
  assert.equal(viaSource.fixes, "möglich");
  // package.json alone never counts as touching the test (it only bundles).
  assert.equal(classifyCase(red, ["package.json"], false).fixes, "nein");
});

test("diffHasEslintDisable: only added lines count", () => {
  assert.equal(diffHasEslintDisable("+  // eslint-disable-next-line no-control-regex\n+  .replace(x)"), true);
  assert.equal(diffHasEslintDisable("-  // eslint-disable-next-line no-control-regex\n+  .replace(y)"), false);
  assert.equal(diffHasEslintDisable(""), false);
  assert.equal(diffHasEslintDisable(undefined), false);
});

test("renderMarkdown: honest wording for a run, for a skipped run, and read-only hand-over", () => {
  const base = {
    date: "2026-12-29", cwd: "C:/repo", head: "abc1234", base: "origin/main", baseSha: "0154d7b5",
    pr: 20, branch: "claude/fuenfzig", branchSource: "gh pr view", fixBranch: "feat/red-id-home-web",
    srcDiffersFromBase: [], nonSrcDiff: ["obsidian/08-STATUS-UND-TESTS.md"],
    relevantFiles: ["package.json", "src/services/backup/photoBackupService.test.ts"],
    diffFiles: ["src/services/backup/photoBackupService.test.ts"],
    branchStat: [" .gitattributes | 1 +", " 2 files changed"], branchFiles: [".gitattributes", "package.json"],
    branchRelevantDiff: [],
    branchPackage: { added: ["test:selftests"], changed: [], removed: [], vitestScripts: ["test"], newVitestScripts: [], newDeps: [], newScriptBodies: ['"test:selftests": "node --test x"'] },
    classification: [{ file: "src/services/backup/photoBackupService.test.ts", title: "exports a | b", fixes: "nein", bundles: "nein", leavesRed: "ja", reason: "keine betroffene Datei | geändert" }],
    summary: { covered: 0, uncovered: 1 },
    fixStat: [" vitest.setup.ts | 3 +"], fixFiles: ["vitest.setup.ts"], fixRelevantFiles: ["vitest.setup.ts"],
    fixTouchesPhotoService: false, fixSetNotesEslintDisable: null, log: ["git fetch --all --prune: exit 0"],
  };
  const ran = renderMarkdown({ ...base, test: { status: "ran", passed: 256, failed: 6, total: 262, files: 36, durationSec: 12.3, exitCode: 1, red: [{ file: "src/x.test.ts", title: "a | b", error: "boom" }] } });
  assert.match(ran, /\*\*256 grün \/ 6 rot\*\*/);
  assert.match(ran, /identisch mit origin\/main/);
  assert.match(ran, /a \\\| b/, "pipes inside titles must not break table 1");
  assert.match(ran, /exports a \\\| b \| nein \| nein \| ja \| keine betroffene Datei \\\| geändert \|/, "pipes in title and reason must not break table 3");
  assert.equal((ran.match(/^\| T1 \|.*$/gm) ?? []).length, 2, "both tables keep exactly one T1 row");
  for (const row of ran.match(/^\| T1 \|.*$/gm) ?? []) {
    const cells = row.split(/(?<!\\)\|/).length - 2; // unescaped pipes only
    assert.ok(cells === 4 || cells === 6, `row has ${cells} cells: ${row}`);
  }
  assert.match(ran, /ohne `package\.json` \(`git diff origin\/main\.\.\.origin\/claude\/fuenfzig -- src\/services\/backup\/photoBackupService\.test\.ts`\)/, "diff line uses the list without package.json");
  assert.match(ran, /Arbeitsbaum \(inkl\. uncommitteter und untracked Dateien\)/);
  assert.match(ran, /Abgedeckt von #20 .*: 0\. Nicht abgedeckt: 1\./);
  assert.match(ran, /git show origin\/feat\/red-id-home-web:vitest\.setup\.ts > vitest\.setup\.ts/);
  assert.doesNotMatch(ran, /git checkout/, "hand-over must stay read-only towards git");
  assert.doesNotMatch(ran, /git merge/);

  const skipped = renderMarkdown({ ...base, test: { status: "skipped", note: "`node_modules/vitest` fehlt." }, classification: [], summary: { covered: 0, uncovered: 0 } });
  assert.match(skipped, /\*\*Nicht gelaufen:\*\* `node_modules\/vitest` fehlt\./);
  assert.match(skipped, /keine roten Tests/);

  const differs = renderMarkdown({ ...base, srcDiffersFromBase: ["src/foo.ts"], test: { status: "ran", passed: 1, failed: 0, total: 1, files: 1, durationSec: 1, exitCode: 0, red: [] }, classification: [], summary: { covered: 0, uncovered: 0 } });
  assert.match(differs, /\*\*Achtung:\*\* Arbeitsbaum weicht von origin\/main ab in: `src\/foo\.ts`/);
  assert.doesNotMatch(differs, /gelten damit als «rot auf main»/, "a differing working tree must not be sold as main");
});
