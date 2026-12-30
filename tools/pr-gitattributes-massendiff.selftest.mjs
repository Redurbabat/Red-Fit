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
  missingInCone,
  parseArgs,
  parseDiffStatSummary,
  parseEolLine,
  parseStatusPorcelain,
  parseTestSummary,
  renderMarkdown,
  scriptRunsVitest,
  selftestExternalPaths,
  SPARSE_DIRS,
  splitEolChanges,
  treeKillCommand,
  VENDOR_ALLOWED_PREFIXES,
  vendorOutsideCone,
} from "./pr-gitattributes-massendiff.mjs";

test("parseEolLine: attr with spaces, empty w/ (skip-worktree), path with spaces, split at last tab", () => {
  // git-ls-files(1): eolattr is e.g. «text eol=lf» — a whitespace regex would put «eol=lf» into the path
  const a = parseEolLine("i/lf    w/crlf  attr/text eol=lf    \tsrc/App.tsx");
  assert.deepEqual(a, { index: "lf", work: "crlf", attr: "text eol=lf", file: "src/App.tsx", onDisk: true });
  const b = parseEolLine("i/lf    w/      attr/                \tvendor/opengym-upstream/api/server.js");
  assert.equal(b.work, "");
  assert.equal(b.onDisk, false);
  assert.equal(b.file, "vendor/opengym-upstream/api/server.js");
  const c = parseEolLine("i/lf    w/crlf  attr/-text           \tsrc/mit leerzeichen/a b.ts\r");
  assert.equal(c.file, "src/mit leerzeichen/a b.ts");
  assert.equal(parseEolLine("i/lf w/lf attr/ src/no-tab.ts"), null);
  assert.equal(parseEolLine(""), null);
  assert.equal(parseEolLine(undefined), null);
});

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
    // skip-worktree (sparse, not on disk): w/ is empty — must still count towards total
    "i/lf    w/      attr/                 \tvendor/opengym-upstream/api/server.js",
    // text=auto eol=lf branch: attr column contains a space; top dir must be «src», not «eol=lf»
    "i/lf    w/crlf  attr/text eol=lf      \tsrc/pages/Home.tsx",
  ].join("\n");
  const c = countEol(out);
  assert.equal(c.total, 8);
  assert.equal(c.skipWorktree, 1);
  assert.equal(c.indexLfWorkCrlf, 3);
  assert.equal(c.withoutVendor, 2);
  assert.equal(c.indexCrlfWorkLf, 1);
  assert.equal(c.workCrlf, 3);
  assert.equal(c.mixed, 1);
  assert.equal(c.wouldChange, 4);
  assert.equal(c.byTopDir.vendor.indexLfWorkCrlf, 1);
  assert.equal(c.byTopDir.src.indexLfWorkCrlf, 2);
  assert.equal(c.byTopDir["eol=lf"], undefined);
  assert.equal(c.byTopDir["(root)"].mixed, 1);
  assert.equal(countEol("").total, 0);
});

test("parseStatusPorcelain / parseDiffStatSummary", () => {
  assert.deepEqual(parseStatusPorcelain(""), { total: 0, untracked: 0, tracked: 0, trackedPaths: [] });
  const s = parseStatusPorcelain(" M src/a.ts\n?? artifacts/\n M src/b.ts\n");
  assert.equal(s.total, 3);
  assert.equal(s.untracked, 1);
  assert.equal(s.tracked, 2);
  assert.deepEqual(s.trackedPaths, ["src/a.ts", "src/b.ts"]);
  const d = parseDiffStatSummary(" src/a.ts | 2 +-\n 8908 files changed, 10 insertions(+), 10 deletions(-)\n");
  assert.equal(d.files, 8908);
  assert.equal(d.insertions, 10);
  assert.equal(d.deletions, 10);
  assert.deepEqual(parseDiffStatSummary(""), { files: 0, insertions: 0, deletions: 0, summary: "" });
  assert.equal(parseDiffStatSummary(" 1 file changed, 1 insertion(+)\n").files, 1);
});

test("splitEolChanges: line-ending-only vs other causes, per path", () => {
  const eol = [
    "i/lf    w/crlf  attr/-text \tsrc/a.ts",
    "i/lf    w/lf    attr/-text \tsrc/b.ts",
    "i/crlf  w/lf    attr/-text \tpublic/c.txt",
  ].join("\n");
  const r = splitEolChanges(["src/a.ts", "src/b.ts", "public/c.txt"], eol);
  assert.equal(r.eol, 2);
  assert.equal(r.other, 1);
  assert.deepEqual(r.otherPaths, ["src/b.ts"]);
  assert.deepEqual(splitEolChanges([], eol), { eol: 0, other: 0, otherPaths: [] });
  // an untracked-only status has no tracked paths → nothing to split
  assert.equal(splitEolChanges(undefined, "").other, 0);
  // the Auftrag case: `* text=auto eol=lf` → attr column «text eol=lf» (with space). All status
  // paths must be recognised as line-ending-only → verdict umbauen, never «offen» through other>0
  const normalising = [
    "i/lf    w/crlf  attr/text eol=lf \tsrc/a.ts",
    "i/lf    w/crlf  attr/text eol=lf \tsrc/mit leerzeichen/a b.ts",
    "i/lf    w/crlf  attr/text eol=crlf\tpublic/c.txt",
  ].join("\n");
  const status = parseStatusPorcelain(" M src/a.ts\n M src/mit leerzeichen/a b.ts\n M public/c.txt\n");
  const n = splitEolChanges(status.trackedPaths, normalising);
  assert.equal(n.eol, 3);
  assert.equal(n.other, 0);
  assert.equal(decide({ normalizes: true, present: true, freshChanged: n.eol, freshOther: n.other, selftests: { status: "ran", green: true, pass: 1, fail: 0, exitCode: 0, script: "t" } }).verdict, "umbauen");
});

test("treeKillCommand: live tree kill, not a dead-pid taskkill", () => {
  assert.deepEqual(treeKillCommand(4242, "win32"), { cmd: "taskkill", args: ["/PID", "4242", "/T", "/F"] });
  assert.deepEqual(treeKillCommand(4242, "linux"), { signal: "SIGKILL", target: -4242 });
});

test("vendorOutsideCone: only the progression subtree may be present", () => {
  assert.equal(VENDOR_ALLOWED_PREFIXES.length, 1);
  assert.equal(SPARSE_DIRS.includes("vendor"), false);
  // `git ls-files -t`: H = on disk, S = skip-worktree (sparse, not on disk)
  const inside = "H vendor/opengym-upstream/frontend/src/lib/progression.js\nH vendor/opengym-upstream/frontend/src/lib/x/y.js\n";
  assert.deepEqual(vendorOutsideCone(inside), { total: 2, skipped: 0, onDisk: 2, outside: 0, sample: [] });
  // the real sparse worktree: ~8.8k S entries outside the cone must NOT count (that made every run «offen»)
  const sparse = `${inside}S vendor/opengym-upstream/api/server.js\nS vendor/opengym-upstream/frontend/src/App.jsx\n`;
  const s = vendorOutsideCone(sparse);
  assert.equal(s.total, 4);
  assert.equal(s.skipped, 2);
  assert.equal(s.onDisk, 2);
  assert.equal(s.outside, 0);
  // a real leak (H outside the cone) still counts
  const leak = `${inside}H vendor/opengym-upstream/api/server.js\nH vendor/opengym-upstream/frontend/src/App.jsx\n`;
  const v = vendorOutsideCone(leak);
  assert.equal(v.total, 4);
  assert.equal(v.outside, 2);
  assert.deepEqual(v.sample, ["vendor/opengym-upstream/api/server.js", "vendor/opengym-upstream/frontend/src/App.jsx"]);
  // untagged output (plain ls-files) is treated as present → never hides a leak
  assert.equal(vendorOutsideCone("vendor/opengym-upstream/api/server.js\n").outside, 1);
  assert.equal(vendorOutsideCone("").total, 0);
});

test("selftestExternalPaths / missingInCone: what the selftests read must be in the cone", () => {
  const src = `
    import { x } from "../vendor/opengym-upstream/frontend/src/lib/progression.js";
    import { test } from "node:test";
    const a = readFileSync(resolve(root, "docs/CLOUDFLARE-DEPLOY.md"), "utf8");
    const b = JSON.parse(readFileSync(resolve(repoRoot, "src-tauri/tauri.conf.json"), "utf8"));
    const c = readFileSync(new URL("../src/services/workout/workoutService.ts", import.meta.url), "utf8");
    const d = readFileSync(resolve(root, "tools/opengym-progression-source.lock.json"), "utf8");
  `;
  const paths = selftestExternalPaths(src);
  assert.deepEqual(paths.sort(), [
    "docs/CLOUDFLARE-DEPLOY.md",
    "src-tauri/tauri.conf.json",
    "src/services/workout/workoutService.ts",
    "vendor/opengym-upstream/frontend/src/lib/progression.js",
  ]);
  // every path the real selftests read is covered by a cone dir or is a root file
  const covered = (p) => SPARSE_DIRS.some((d) => p.startsWith(`${d}/`)) || !p.includes("/");
  for (const p of paths) assert.ok(covered(p), `cone misses ${p}`);
  assert.deepEqual(missingInCone(paths, (p) => p !== "docs/CLOUDFLARE-DEPLOY.md"), ["docs/CLOUDFLARE-DEPLOY.md"]);
  assert.deepEqual(missingInCone([], () => false), []);
  assert.deepEqual(selftestExternalPaths(""), []);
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
  // tester cases: .gitattributes missing in the worktree → measurement invalid → offen, not übernehmen
  const noFile = decide({ normalizes: false, present: true, freshChanged: 0, gitattributesPresent: false, selftests: green });
  assert.equal(noFile.verdict, "offen");
  assert.match(noFile.reasons[0], /ohne \.gitattributes gemessen/);
  // changed files not explained by line endings → offen with a pointer to diff --stat
  const other = decide({ normalizes: false, present: true, freshChanged: 0, freshOther: 3, selftests: green });
  assert.equal(other.verdict, "offen");
  assert.match(other.reasons[0], /3 geänderte Dateien .* nicht durch Zeilenenden/);
  // vendor/ leaked into the cone → offen
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, vendorOutside: 8000, selftests: green }).verdict, "offen");
  // selftests red only because cone paths are missing → offen (tooling), not umbauen
  const toolingRed = decide({
    normalizes: false, present: true, freshChanged: 0,
    selftests: { ...red, missingPaths: ["docs/CLOUDFLARE-DEPLOY.md"] },
  });
  assert.equal(toolingRed.verdict, "offen");
  assert.match(toolingRed.reasons[0], /Werkzeuggrund/);
  // selftests red with nothing missing → still umbauen
  assert.equal(decide({ normalizes: false, present: true, freshChanged: 0, selftests: { ...red, missingPaths: [] } }).verdict, "umbauen");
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
    existing: {
      autocrlf: "true", autocrlfOrigin: "file:C:/Users/x/.gitconfig\ttrue",
      eol: countEol("i/lf w/crlf attr/ \tsrc/a.ts\ni/lf w/crlf attr/ \tvendor/b.js\n"),
    },
    fresh: {
      status: "ok", note: "", vendorPresent: false, gitattributesPresent: true, gitattributesMatches: true,
      autocrlfOrigin: "file:C:/Users/x/.gitconfig\ttrue",
      vendor: { total: 8908, skipped: 8838, onDisk: 70, outside: 0, sample: [] },
      status_: parseStatusPorcelain(""), diffStat: parseDiffStatSummary(""), eol: countEol(""),
      split: { eol: 0, other: 0, otherPaths: [] },
      requiredPaths: ["docs/CLOUDFLARE-DEPLOY.md", "src-tauri/tauri.conf.json"], missingPaths: [],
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
  assert.match(md, /core\.autocrlf Herkunft \(--show-origin\) \| file:C:\/Users\/x\/\.gitconfig/);
  assert.match(md, /davon allein durch Zeilenenden \| \*\*0\*\*/);
  assert.match(md, /8908, davon Sparse\/nicht auf Platte \(S\): 8838, auf Platte \(H\): 70/);
  assert.match(md, /auf Platte ausserhalb des erlaubten Teilbaums \| 0 \|/);
  assert.match(md, /Inhalt = git show/);
  assert.match(md, /2 geprüft, fehlend: 0/);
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
