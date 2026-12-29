/** Dependency-free checks for the pure helpers of tools/pr-gitattributes-massendiff.mjs.
 * Run: node --test tools/pr-gitattributes-massendiff.selftest.mjs
 * (also discovered by tools/offline-regressions.mjs). No git, no npm, no network.
 */
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  classifyGitattributes,
  countEol,
  decide,
  diffDependencies,
  diffScripts,
  parseArgs,
  parseDiffStatSummary,
  parseStatusPorcelain,
  parseTestSummary,
  renderMarkdown,
  scriptRunsVitest,
  SPARSE_DIRS,
} from "./pr-gitattributes-massendiff.mjs";

test("parseArgs: defaults, flags, errors", () => {
  const d = parseArgs([]);
  assert.equal(d.branch, "claude/fuenfzig");
  assert.equal(d.fetch, true);
  assert.equal(d.runSelftests, true);
  const a = parseArgs(["--branch", "x/y", "--no-fetch", "--skip-selftests", "--keep", "--test-timeout", "3"]);
  assert.equal(a.branch, "x/y");
  assert.equal(a.fetch, false);
  assert.equal(a.runSelftests, false);
  assert.equal(a.keep, true);
  assert.equal(a.testTimeoutMin, 3);
  assert.throws(() => parseArgs(["--branch"]), /needs a value/);
  assert.throws(() => parseArgs(["--test-timeout", "0"]), /positive/);
  assert.throws(() => parseArgs(["--nope"]), /unknown argument/);
});

test("classifyGitattributes: * -text disables, no normalisation", () => {
  const c = classifyGitattributes("* -text\n");
  assert.equal(c.present, true);
  assert.equal(c.normalizes, false);
  assert.equal(c.disables, true);
  assert.match(c.verdict, /keine Normalisierung/);
  assert.equal(c.rules.length, 1);
});

test("classifyGitattributes: text=auto / eol=lf normalise, comments ignored, missing file", () => {
  assert.equal(classifyGitattributes("# comment\n* text=auto\n*.sh eol=lf\n").normalizes, true);
  assert.equal(classifyGitattributes("*.ts text\n").normalizes, true);
  assert.equal(classifyGitattributes("*.bat eol=crlf\n").normalizes, true);
  assert.equal(classifyGitattributes("*.png binary\n").normalizes, false);
  assert.equal(classifyGitattributes("*.png binary\n").disables, true);
  assert.equal(classifyGitattributes("").verdict, "leer (keine Regel)");
  assert.equal(classifyGitattributes("*.md diff=markdown\n").verdict, "keine Zeilenenden-Regel");
  const missing = classifyGitattributes(null);
  assert.equal(missing.present, false);
  assert.equal(missing.verdict, "nicht vorhanden");
});

test("countEol: index lf / work crlf counted, vendor separated", () => {
  const out = [
    "i/lf    w/crlf  attr/                 \tsrc/App.tsx",
    "i/lf    w/crlf  attr/                 \tvendor/x/a.js",
    "i/lf    w/lf    attr/                 \ttools/b.mjs",
    "i/crlf  w/lf    attr/                 \tpublic/c.txt",
    "i/-text w/-text attr/-text            \tpublic/icon.png",
    "i/mixed w/mixed attr/                 \tREADME.md",
  ].join("\n");
  const c = countEol(out);
  assert.equal(c.total, 6);
  assert.equal(c.indexLfWorkCrlf, 2);
  assert.equal(c.withoutVendor, 1);
  assert.equal(c.indexCrlfWorkLf, 1);
  assert.equal(c.workCrlf, 2);
  assert.equal(c.mixed, 1);
  assert.equal(c.wouldChange, 3);
  assert.equal(c.byTopDir.vendor.indexLfWorkCrlf, 1);
  assert.equal(c.byTopDir["(root)"].mixed, 1);
  assert.equal(countEol("").total, 0);
});

test("parseStatusPorcelain / parseDiffStatSummary", () => {
  assert.deepEqual(parseStatusPorcelain(""), { total: 0, untracked: 0, tracked: 0 });
  const s = parseStatusPorcelain(" M src/a.ts\n?? artifacts/\n M src/b.ts\n");
  assert.equal(s.total, 3);
  assert.equal(s.untracked, 1);
  assert.equal(s.tracked, 2);
  const d = parseDiffStatSummary(" src/a.ts | 2 +-\n 8908 files changed, 10 insertions(+), 10 deletions(-)\n");
  assert.equal(d.files, 8908);
  assert.equal(d.insertions, 10);
  assert.equal(d.deletions, 10);
  assert.deepEqual(parseDiffStatSummary(""), { files: 0, insertions: 0, deletions: 0, summary: "" });
  assert.equal(parseDiffStatSummary(" 1 file changed, 1 insertion(+)\n").files, 1);
});

test("diffScripts / diffDependencies / scriptRunsVitest", () => {
  const base = { scripts: { test: "vitest run", lint: "eslint ." }, devDependencies: { vitest: "^3.2.4" } };
  const next = {
    scripts: { test: "vitest run", lint: "eslint . --max-warnings 0", "test:selftests": "node tools/offline-regressions.mjs" },
    devDependencies: { vitest: "^3.2.4", tsx: "^4.0.0" },
    dependencies: {},
  };
  const s = diffScripts(base, next);
  assert.deepEqual(s.added, [{ name: "test:selftests", command: "node tools/offline-regressions.mjs" }]);
  assert.equal(s.changed.length, 1);
  assert.deepEqual(s.removed, []);
  const deps = diffDependencies(base, next);
  assert.deepEqual(deps, [{ kind: "devDependencies", name: "tsx", version: "^4.0.0", change: "neu" }]);
  assert.deepEqual(diffDependencies(base, base), []);
  assert.equal(scriptRunsVitest("node tools/offline-regressions.mjs", next.scripts), false);
  assert.equal(scriptRunsVitest("vitest run --reporter=json", next.scripts), true);
  assert.equal(scriptRunsVitest("npm run test && node x.mjs", next.scripts), true);
  assert.equal(scriptRunsVitest("npm run test:foo", { "test:foo": "node a.mjs" }), false);
  assert.equal(scriptRunsVitest(undefined, {}), false);
  // self-reference must not recurse forever
  assert.equal(scriptRunsVitest("npm run loop", { loop: "npm run loop" }), false);
});

test("parseTestSummary: node --test TAP and spec, vitest, mixed, exit code", () => {
  const tap = "# tests 201\n# pass 201\n# fail 0\n";
  assert.deepEqual(parseTestSummary(tap, 0), { pass: 201, fail: 0, found: true, green: true });
  const spec = "ℹ tests 27\nℹ pass 25\nℹ fail 2\n";
  const r = parseTestSummary(spec, 1);
  assert.equal(r.fail, 2);
  assert.equal(r.green, false);
  const vitest = " Test Files  22 passed (22)\n      Tests  262 passed (262)\n";
  assert.deepEqual(parseTestSummary(vitest, 0), { pass: 262, fail: 0, found: true, green: true });
  const vitestRed = "      Tests  6 failed | 256 passed (262)\n";
  const v = parseTestSummary(vitestRed, 1);
  assert.equal(v.pass, 256);
  assert.equal(v.fail, 6);
  const mixed = `${tap}\n${vitestRed}`;
  const m = parseTestSummary(mixed, 1);
  assert.equal(m.pass, 457);
  assert.equal(m.fail, 6);
  // exit 1 without parsable summary → not green, not found
  const none = parseTestSummary("npm ERR! missing script", 1);
  assert.equal(none.found, false);
  assert.equal(none.green, false);
  // exit 0 but a fail line → not green
  assert.equal(parseTestSummary("# pass 1\n# fail 1\n", 0).green, false);
});

test("decide: übernehmen only with -text + 0 fresh + green; umbauen; offen", () => {
  const green = { status: "ran", green: true, pass: 201, fail: 0, exitCode: 0, script: "test:selftests" };
  const red = { status: "ran", green: false, pass: 195, fail: 6, exitCode: 1, script: "test:selftests" };
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, selftests: green }).verdict, "übernehmen");
  assert.equal(decide({ normalizes: true, present: true, freshChanged: 0, selftests: green }).verdict, "umbauen");
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 12, selftests: green }).verdict, "umbauen");
  const r = decide({ normalizes: false, present: true, freshChanged: 0, selftests: red });
  assert.equal(r.verdict, "umbauen");
  assert.match(r.reasons[0], /rot \(195 grün \/ 6 rot/);
  assert.equal(decide({ normalizes: false, present: false, freshChanged: 0, selftests: green }).verdict, "umbauen");
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, selftests: { status: "missing-script", script: "test:selftests" } }).verdict, "umbauen");
  // tooling failures → offen, not umbauen
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, selftests: { status: "timeout" } }).verdict, "offen");
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, selftests: { status: "skipped" } }).verdict, "offen");
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, freshStatus: "worktree-failed", selftests: { status: "not-run" } }).verdict, "offen");
  // measured negative beats open measurement
  assert.equal(decide({ normalizes: true, present: true, freshChanged: 0, freshStatus: "worktree-failed", selftests: { status: "not-run" } }).verdict, "umbauen");
});

test("renderMarkdown: complete report without crashing, pipes escaped, no git checkout advice", () => {
  const data = {
    date: "2026-12-29", branch: "claude/fuenfzig", head: "abc1234", base: "origin/main", gitVersion: "git version 2.47.1.windows.1",
    script: "test:selftests",
    gitattributesText: "* -text\n",
    gitattributes: classifyGitattributes("* -text\n"),
    packageDiff: {
      scripts: { added: [{ name: "test:selftests", command: "node tools/offline-regressions.mjs" }], changed: [], removed: [] },
      dependencies: [], runsVitest: false, scriptCommand: "node tools/offline-regressions.mjs",
    },
    existing: { autocrlf: "true", eol: countEol("i/lf w/crlf attr/ \tsrc/a.ts\ni/lf w/crlf attr/ \tvendor/b.js\n") },
    fresh: {
      status: "ok", note: "", vendorPresent: false, gitattributesPresent: true,
      status_: parseStatusPorcelain(""), diffStat: parseDiffStatSummary(""), eol: countEol(""),
    },
    selftests: { status: "ran", green: true, pass: 201, fail: 0, exitCode: 0, durationMs: 4200, install: "root node_modules verlinkt (Junction)", tail: ["# pass 201", "# fail 0"], script: "test:selftests" },
    cleanup: { removed: true, note: "", listAfter: ["C:/Users/x/Developer/Red-Fit  abc1234 [main]"] },
    leftovers: ["C:/Users/x/Developer/Red-Fit-fuenfzig"],
    log: ["a | b"],
    decision: decide({ normalizes: false, present: true, freshChanged: 0, selftests: { status: "ran", green: true, pass: 201, fail: 0, exitCode: 0, script: "test:selftests" } }),
  };
  const md = renderMarkdown(data);
  assert.match(md, /Entscheidung: \*\*übernehmen\*\*/);
  assert.match(md, /\| davon ohne vendor\/ \| \*\*1\*\* \|/);
  assert.match(md, /GRÜN, 201 grün \/ 0 rot/);
  assert.match(md, /a \\\| b/);
  assert.match(md, /Red-Fit-fuenfzig/);
  assert.doesNotMatch(md, /git checkout origin/);
  assert.match(md, /Kein merge, kein push/);
  // missing .gitattributes and unmeasured fresh checkout render too
  const md2 = renderMarkdown({
    ...data, gitattributesText: null, gitattributes: classifyGitattributes(null), packageDiff: null,
    fresh: { status: "worktree-failed", note: "fatal: x" }, selftests: { status: "not-run", script: "test:selftests" },
    decision: { verdict: "offen", reasons: ["x"] },
  });
  assert.match(md2, /Nicht vorhanden im Branch/);
  assert.match(md2, /Nicht gemessen: worktree-failed/);
  assert.equal(SPARSE_DIRS.includes("vendor"), false);
});
