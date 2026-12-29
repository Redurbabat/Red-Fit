#!/usr/bin/env node
/**
 * RED Fit — one-command check: which red Vitest cases on the base does a PR branch
 * fix, merely bundle into a new npm script, or leave red?
 *
 *   node tools/pr-abgleich-rote-tests.mjs [--pr 20] [--branch claude/fuenfzig]
 *        [--fix-branch feat/red-id-home-web] [--base origin/main]
 *        [--out .red-loop-anhang/pr20-rote-tests.gemessen.md]
 *        [--no-fetch] [--skip-test] [--test-timeout <min>] [--check]
 *
 * Sequence (per Auftrag «#20 gegen rote Tests auf main abgleichen»):
 *   1. git fetch --all --prune            (unless --no-fetch)
 *   2. vitest run --reporter=json          in THIS worktree; red cases + file names
 *      are taken from the JSON, never from reading test sources. A JSON left by
 *      an earlier run is deleted first, so a crashed vitest reads as "Nicht
 *      gelaufen", never as stale numbers. The WORKING TREE (incl. uncommitted and
 *      untracked files) must not differ from the base under src/, vitest.setup.ts,
 *      vite.config.ts or package.json for the numbers to count as "rot auf main";
 *      the script measures that with git diff + ls-files --others and says so.
 *   3. git diff --stat base...origin/<branch>, git diff --name-only, and
 *      git diff base...origin/<branch> -- <files of the red tests + source +
 *      vitest.setup.ts + vite.config.ts> (package.json excluded: it can only
 *      bundle, never fix)
 *   4. git show origin/<branch>:package.json → does any new/changed script run
 *      vitest ("bündelt nur")? New dependencies?
 *   5. Same name-only/stat view for the fix branch (#18), so the hand-over to
 *      «Root-PWA Build grün machen» rests on a measured file list.
 *
 * Read-only towards git: no checkout, no merge, no worktree, no push. Writes only
 * the report (.md + .json) under .red-loop-anhang/ and a temp vitest JSON under
 * artifacts/ (git-ignored).
 *
 * Pure helpers are exported and covered by tools/pr-abgleich-rote-tests.selftest.mjs.
 */
import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");

export const DEFAULTS = Object.freeze({
  pr: 20,
  branch: "claude/fuenfzig",
  fixBranch: "feat/red-id-home-web",
  base: "origin/main",
  out: ".red-loop-anhang/pr20-rote-tests.gemessen.md",
  testTimeoutMin: 10,
});

/** Test infrastructure that can turn a red Vitest case green without touching it. */
export const TEST_INFRA_FILES = Object.freeze(["vitest.setup.ts", "vite.config.ts", "package.json"]);

// ---------------------------------------------------------------- pure helpers

export function parseArgs(argv) {
  const args = { ...DEFAULTS, fetch: true, runTests: true, check: false };
  const needValue = (flag, i) => {
    const v = argv[i + 1];
    if (v === undefined || v.startsWith("--")) {
      throw new Error(`Usage: ${flag} needs a value`);
    }
    return v;
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    switch (a) {
      case "--pr": args.pr = Number(needValue(a, i++)); break;
      case "--branch": args.branch = needValue(a, i++); break;
      case "--fix-branch": args.fixBranch = needValue(a, i++); break;
      case "--base": args.base = needValue(a, i++); break;
      case "--out": args.out = needValue(a, i++); break;
      case "--test-timeout": args.testTimeoutMin = Number(needValue(a, i++)); break;
      case "--no-fetch": args.fetch = false; break;
      case "--skip-test": args.runTests = false; break;
      case "--check": args.check = true; break;
      default: throw new Error(`Usage: unknown argument ${a}`);
    }
  }
  if (!Number.isFinite(args.pr) || !Number.isFinite(args.testTimeoutMin)) {
    throw new Error("Usage: --pr and --test-timeout need numbers");
  }
  return args;
}

/** Splits command output into trimmed, non-empty lines. */
export function lines(text) {
  return (text ?? "").split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
}

/** Repo-relative, forward-slash path for a vitest file name (absolute). */
export function toRepoPath(fileName, repoRoot = root) {
  const rel = relative(repoRoot, fileName).replace(/\\/g, "/");
  return rel.startsWith("..") ? fileName.replace(/\\/g, "/") : rel;
}

/**
 * Vitest `--reporter=json` → list of red cases with file, title, first error line.
 * Also returns totals so the report can say "256 grün / 6 rot" from the run.
 */
export function parseVitestJson(json, repoRoot = root) {
  const data = typeof json === "string" ? JSON.parse(json) : json;
  const red = [];
  for (const file of data.testResults ?? []) {
    const repoPath = toRepoPath(file.name, repoRoot);
    for (const t of file.assertionResults ?? []) {
      if (t.status !== "failed") continue;
      const message = (t.failureMessages ?? [])[0] ?? "";
      red.push({
        file: repoPath,
        title: t.fullName || t.title,
        error: message.split(/\r?\n/)[0].trim(),
      });
    }
    // A file that failed to collect (import error, syntax error) has no cases.
    if (file.status === "failed" && (file.assertionResults ?? []).length === 0) {
      red.push({ file: repoPath, title: "(Datei nicht ladbar)", error: (file.message ?? "").split(/\r?\n/)[0].trim() });
    }
  }
  return {
    total: data.numTotalTests ?? 0,
    passed: data.numPassedTests ?? 0,
    failed: data.numFailedTests ?? 0,
    files: data.numTotalTestSuites ?? (data.testResults ?? []).length,
    red,
  };
}

/** `src/a/b.test.ts` → `src/a/b.ts` (also .tsx/.js variants). */
export function sourceFileFor(testFile) {
  const m = testFile.match(/^(.*)\.(test|spec)\.([cm]?[jt]sx?)$/);
  return m ? `${m[1]}.${m[3]}` : null;
}

/** All files whose change could turn a red test green: test, its source, infra. */
export function relevantFilesFor(redCases) {
  const set = new Set();
  for (const c of redCases) {
    set.add(c.file);
    const src = sourceFileFor(c.file);
    if (src) set.add(src);
  }
  for (const f of TEST_INFRA_FILES) set.add(f);
  return [...set].sort();
}

/**
 * Files for the "Diff an den Dateien der roten Tests" measurement. Same as
 * relevantFilesFor() minus package.json: a changed package.json can only bundle
 * (new npm script), never fix a case, so counting its diff lines would make the
 * number non-zero for every PR that adds a script.
 */
export function diffFilesFor(redCases) {
  return relevantFilesFor(redCases).filter((f) => f !== "package.json");
}

/** Paths whose working-tree state changes what vitest measures (src, setup, config, package.json). */
export function isTestRelevantPath(file) {
  return file.startsWith("src/") || TEST_INFRA_FILES.includes(file);
}

/**
 * Deletes a report file left by an earlier run so a crashed/aborted vitest can
 * never be mistaken for a fresh measurement. Returns true if something was removed.
 */
export function removeStaleFile(path) {
  const existed = existsSync(path);
  rmSync(path, { force: true });
  return existed;
}

/** Escapes a value for a Markdown table cell (pipes and line breaks). */
export function cell(value) {
  return String(value ?? "").replace(/\r?\n/g, " ").replace(/\|/g, "\\|");
}

/** Which npm scripts of a package.json text invoke vitest? Returns {scripts, vitestScripts}. */
export function scriptsRunningVitest(packageJsonText) {
  let pkg;
  try {
    pkg = JSON.parse(packageJsonText);
  } catch {
    return { scripts: {}, vitestScripts: [], parseError: true };
  }
  const scripts = pkg.scripts ?? {};
  const vitestScripts = Object.entries(scripts)
    .filter(([, cmd]) => /\bvitest\b/.test(cmd) || /\bnpm run test\b(?![:-])/.test(cmd) || /\bnpm test\b/.test(cmd))
    .map(([name]) => name);
  return { scripts, vitestScripts, deps: pkg.dependencies ?? {}, devDeps: pkg.devDependencies ?? {} };
}

/** Diff of two script maps: added, removed, changed names. */
export function diffScripts(before, after) {
  const added = Object.keys(after).filter((k) => !(k in before));
  const removed = Object.keys(before).filter((k) => !(k in after));
  const changed = Object.keys(after).filter((k) => k in before && before[k] !== after[k]);
  return { added, removed, changed };
}

/** Dependencies present in `after` but not (or with another version) in `before`. */
export function newDependencies(before, after) {
  const all = (p) => ({ ...(p.deps ?? {}), ...(p.devDeps ?? {}) });
  const b = all(before);
  const a = all(after);
  return Object.keys(a).filter((k) => b[k] !== a[k]);
}

/**
 * Classification per red case. `touched` = files the PR changes; `bundles` =
 * the PR adds/changes a script that runs vitest without touching the files.
 *   behebt?   → "möglich" when test/source/infra is touched (proof needs a run on the branch)
 *   bündelt   → "ja" when untouched but a new vitest-running script exists
 *   lässt rot → "ja" when untouched (regardless of bundling: running ≠ fixing)
 */
export function classifyCase(redCase, touched, bundles) {
  const files = [redCase.file, sourceFileFor(redCase.file), ...TEST_INFRA_FILES.filter((f) => f !== "package.json")].filter(Boolean);
  const hits = files.filter((f) => touched.includes(f));
  if (hits.length > 0) {
    return { fixes: "möglich", bundles: "nein", leavesRed: "offen", reason: `berührt ${hits.join(", ")}; Lauf im Branch nötig` };
  }
  return {
    fixes: "nein",
    bundles: bundles ? "ja" : "nein",
    leavesRed: "ja",
    reason: bundles ? "neues Skript lässt vitest mitlaufen, ändert aber keine betroffene Datei" : "keine betroffene Datei geändert",
  };
}

/** True if a unified diff text contains an eslint-disable comment (fix vs. plaster). */
export function diffHasEslintDisable(diffText) {
  return /^\+.*eslint-disable/m.test(diffText ?? "");
}

export function renderMarkdown(r) {
  const out = [];
  out.push(`# PR #${r.pr} gegen rote Tests auf ${r.base} (gemessen)`);
  out.push("");
  out.push(`Gemessen am ${r.date} mit \`node tools/pr-abgleich-rote-tests.mjs\` in \`${r.cwd}\` (HEAD \`${r.head}\`).`);
  out.push(`Basis \`${r.base}\` = \`${r.baseSha}\`. Branch #${r.pr} = \`${r.branch}\` (${r.branchSource}). Fix-Branch = \`${r.fixBranch}\`.`);
  out.push("");
  out.push("## 1. Testlauf");
  out.push("");
  if (r.test.status === "ran") {
    out.push(`\`vitest run --reporter=json\`: **${r.test.passed} grün / ${r.test.failed} rot** von ${r.test.total} Tests in ${r.test.files} Dateien, Dauer ${r.test.durationSec} s, Exit ${r.test.exitCode}.`);
    out.push(r.srcDiffersFromBase.length === 0
      ? `Arbeitsbaum (inkl. uncommitteter und untracked Dateien) unter \`src/\`, \`vitest.setup.ts\`, \`vite.config.ts\` und \`package.json\` **identisch mit ${r.base}** bis auf: ${r.nonSrcDiff.length ? r.nonSrcDiff.map((f) => `\`${f}\``).join(", ") : "nichts"}. Die Zahlen gelten damit als «rot auf main».`
      : `**Achtung:** Arbeitsbaum weicht von ${r.base} ab in: ${r.srcDiffersFromBase.map((f) => `\`${f}\``).join(", ")}. Die Zahlen gelten für diesen Arbeitsbaum, nicht zwingend für main.`);
    out.push("");
    out.push("| Nr | Datei | Test | Fehler (erste Zeile) |");
    out.push("|---|---|---|---|");
    r.test.red.forEach((c, i) => out.push(`| T${i + 1} | \`${cell(c.file)}\` | ${cell(c.title)} | ${cell(c.error)} |`));
    if (r.test.red.length === 0) out.push("| – | – | keine roten Tests | – |");
  } else {
    out.push(`**Nicht gelaufen:** ${r.test.note}`);
  }
  out.push("");
  out.push(`## 2. Was #${r.pr} (\`${r.branch}\`) ändert`);
  out.push("");
  out.push("```");
  out.push(...(r.branchStat.length ? r.branchStat : ["(leer: Branch identisch mit Basis oder nicht vorhanden)"]));
  out.push("```");
  out.push("");
  out.push(`Dateien: ${r.branchFiles.length ? r.branchFiles.map((f) => `\`${f}\``).join(", ") : "keine"}.`);
  out.push(`Diff an den Dateien der roten Tests ohne \`package.json\` (\`git diff ${r.base}...origin/${r.branch} -- ${r.diffFiles.join(" ")}\`): **${r.branchRelevantDiff.length === 0 ? "leer" : `${r.branchRelevantDiff.length} Zeilen`}**.`);
  out.push("");
  if (r.branchPackage) {
    const p = r.branchPackage;
    out.push(`\`git show origin/${r.branch}:package.json\`: Skripte neu ${p.added.length ? p.added.map((s) => `\`${s}\``).join(", ") : "keine"}, geändert ${p.changed.length ? p.changed.map((s) => `\`${s}\``).join(", ") : "keine"}, entfernt ${p.removed.length ? p.removed.join(", ") : "keine"}.`);
    out.push(`Skripte, die vitest aufrufen: ${p.vitestScripts.length ? p.vitestScripts.map((s) => `\`${s}\``).join(", ") : "keine"}${p.newVitestScripts.length ? ` (davon neu/geändert: ${p.newVitestScripts.map((s) => `\`${s}\``).join(", ")})` : ""}.`);
    out.push(`Neue oder geänderte Dependencies gegenüber HEAD: ${p.newDeps.length ? p.newDeps.map((d) => `\`${d}\``).join(", ") : "keine"}.`);
    if (p.newScriptBodies.length) {
      out.push("");
      out.push("```");
      out.push(...p.newScriptBodies);
      out.push("```");
    }
  } else {
    out.push(`\`package.json\` ist in #${r.pr} unverändert oder nicht lesbar.`);
  }
  out.push("");
  out.push("## 3. Einordnung je rotem Test");
  out.push("");
  out.push("| Nr | Test | behebt #" + r.pr + " | bündelt nur | lässt rot | Grund |");
  out.push("|---|---|---|---|---|---|");
  r.classification.forEach((c, i) => out.push(`| T${i + 1} | \`${cell(c.file)}\` › ${cell(c.title)} | ${c.fixes} | ${c.bundles} | ${c.leavesRed} | ${cell(c.reason)} |`));
  if (r.classification.length === 0) out.push("| – | keine roten Tests | – | – | – | – |");
  out.push("");
  out.push(`**Abgedeckt von #${r.pr} (möglich, Lauf im Branch offen): ${r.summary.covered}. Nicht abgedeckt: ${r.summary.uncovered}.** Nur die nicht abgedeckten dürfen im Teil «Root-PWA Build grün machen» selbst behoben werden.`);
  out.push("");
  out.push(`## 4. Fix-Quelle \`${r.fixBranch}\``);
  out.push("");
  out.push("```");
  out.push(...(r.fixStat.length ? r.fixStat : ["(leer)"]));
  out.push("```");
  out.push("");
  out.push(`Berührt von den relevanten Dateien: ${r.fixRelevantFiles.length ? r.fixRelevantFiles.map((f) => `\`${f}\``).join(", ") : "keine"}.`);
  out.push(`Berührt \`src/services/backup/photoBackupService.ts\`: **${r.fixTouchesPhotoService ? "ja" : "nein"}**.`);
  out.push(`\`setNotes.ts\`-Diff enthält \`eslint-disable\`: **${r.fixSetNotesEslintDisable === null ? "nicht geändert" : r.fixSetNotesEslintDisable ? "ja (Pflaster, nicht Fix)" : "nein"}**.`);
  out.push("");
  out.push("Übernahme nur lesend, Datei für Datei (kein checkout, kein merge):");
  out.push("");
  out.push("```");
  for (const f of r.fixRelevantFiles) out.push(`git show origin/${r.fixBranch}:${f} > ${f}`);
  if (r.fixRelevantFiles.length === 0) out.push("(keine Datei)");
  out.push("```");
  out.push("");
  out.push("## 5. Protokoll");
  out.push("");
  out.push("```");
  out.push(...r.log);
  out.push("```");
  out.push("");
  return out.join("\n");
}

// ---------------------------------------------------------------- side effects

function run(cmd, args, options = {}) {
  const result = spawnSync(cmd, args, {
    cwd: options.cwd ?? root,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    stdio: "pipe",
    shell: false,
    ...(options.timeout ? { timeout: options.timeout } : {}),
  });
  return {
    ok: result.status === 0,
    pid: result.pid,
    status: result.status ?? -1,
    stdout: (result.stdout ?? "").toString(),
    stderr: (result.stderr ?? "").toString(),
    error: result.error,
    timedOut: result.error?.code === "ETIMEDOUT",
  };
}
const git = (args, options) => run("git", args, options);

function resolveBranch(args, log) {
  const gh = run(process.platform === "win32" ? "gh.exe" : "gh", ["pr", "view", String(args.pr), "--json", "headRefName,title"]);
  if (gh.ok) {
    try {
      const data = JSON.parse(gh.stdout);
      log.push(`gh pr view ${args.pr}: ${data.headRefName} («${data.title}»)`);
      return { branch: data.headRefName, title: data.title, source: "gh pr view" };
    } catch {
      log.push(`gh pr view ${args.pr}: Antwort nicht lesbar, nehme --branch`);
    }
  } else {
    log.push(`gh pr view ${args.pr}: nicht verfügbar (${gh.error?.code ?? `exit ${gh.status}`}), nehme --branch ${args.branch}`);
  }
  return { branch: args.branch, title: null, source: "--branch (gh nicht verfügbar)" };
}

function runVitest(args, log) {
  const vitestBin = join(root, "node_modules", "vitest", "vitest.mjs");
  if (!existsSync(vitestBin)) {
    log.push("vitest: node_modules/vitest fehlt → npm ci nötig; Testlauf übersprungen");
    return { status: "skipped", note: "`node_modules/vitest` fehlt. Zuerst `npm ci`, dann erneut ausführen." };
  }
  mkdirSync(join(root, "artifacts"), { recursive: true });
  const outFile = join(root, "artifacts", "vitest-rote-tests.json");
  // A JSON left by an earlier run must never be read as this run's result
  // (vitest crash, config error, timeout → no file written → "Nicht gelaufen").
  if (removeStaleFile(outFile)) log.push("vitest: alte artifacts/vitest-rote-tests.json gelöscht");
  const started = Date.now();
  const res = run(process.execPath, [vitestBin, "run", "--reporter=json", `--outputFile=${outFile}`], {
    timeout: args.testTimeoutMin * 60_000,
  });
  const durationSec = Math.round((Date.now() - started) / 100) / 10;
  log.push(`vitest run --reporter=json: exit ${res.status}, ${durationSec} s${res.timedOut ? ", ZEITLIMIT" : ""}`);
  if (res.timedOut) {
    // spawnSync only kills the direct child; on Windows vitest worker processes
    // would keep running. Best effort: kill the whole tree by parent PID.
    if (process.platform === "win32" && res.pid) {
      const tk = run("taskkill", ["/PID", String(res.pid), "/T", "/F"]);
      log.push(`taskkill /PID ${res.pid} /T /F: exit ${tk.status}`);
    }
    return { status: "skipped", note: `Zeitlimit ${args.testTimeoutMin} min erreicht. Prüfen, ob \`vendor/\` im Lauf ist (vite.config.ts test.exclude) und ob im Task-Manager noch node-Prozesse von vitest laufen.` };
  }
  if (!existsSync(outFile)) {
    log.push(`vitest: keine JSON-Ausgabe. stderr: ${lines(res.stderr).slice(0, 5).join(" | ")}`);
    return { status: "skipped", note: `Vitest schrieb keine JSON-Datei (exit ${res.status}). Erste stderr-Zeilen stehen im Protokoll.` };
  }
  let parsed;
  try {
    parsed = parseVitestJson(readFileSync(outFile, "utf8"));
  } catch (err) {
    log.push(`vitest: JSON nicht lesbar: ${err instanceof Error ? err.message : String(err)}`);
    return { status: "skipped", note: `Vitest-JSON unvollständig oder nicht lesbar (exit ${res.status}); Lauf vermutlich abgebrochen. Protokoll beachten.` };
  }
  return { status: "ran", exitCode: res.status, durationSec, ...parsed };
}

function nameOnly(base, ref, paths = []) {
  const res = git(["diff", "--name-only", `${base}...${ref}`, "--", ...paths]);
  return res.ok ? lines(res.stdout) : [];
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  const log = [];

  if (args.check) {
    const v = git(["--version"]);
    const gh = run(process.platform === "win32" ? "gh.exe" : "gh", ["auth", "status"]);
    console.log(`git: ${v.stdout.trim() || v.error?.code}`);
    console.log(`gh: ${gh.ok ? "angemeldet" : gh.error?.code ?? `exit ${gh.status}`}`);
    console.log(`node_modules/vitest: ${existsSync(join(root, "node_modules", "vitest", "vitest.mjs")) ? "vorhanden" : "fehlt"}`);
    console.log(`HEAD: ${git(["rev-parse", "--short", "HEAD"]).stdout.trim()}`);
    return;
  }

  if (args.fetch) {
    const f = git(["fetch", "--all", "--prune"]);
    log.push(`git fetch --all --prune: exit ${f.status}${f.ok ? "" : ` (${lines(f.stderr).slice(-1)[0] ?? "Fehler"})`}`);
  } else {
    log.push("git fetch übersprungen (--no-fetch)");
  }

  const baseSha = git(["rev-parse", "--short", args.base]).stdout.trim();
  const head = git(["rev-parse", "--short", "HEAD"]).stdout.trim();
  log.push(`${args.base} = ${baseSha || "nicht auflösbar"}, HEAD = ${head}`);
  if (!baseSha) throw new Error(`Basis ${args.base} nicht auflösbar. Zuerst git fetch.`);

  const { branch, source: branchSource } = resolveBranch(args, log);
  for (const ref of [`origin/${branch}`, `origin/${args.fixBranch}`]) {
    const ok = git(["rev-parse", "--verify", "--quiet", ref]).ok;
    log.push(`${ref}: ${ok ? "vorhanden" : "FEHLT"}`);
  }

  // Where does the WORKING TREE differ from the base? Vitest runs on the working
  // tree, so uncommitted edits and untracked files count too, not only HEAD.
  const worktreeDiff = [...new Set([
    ...lines(git(["diff", "--name-only", args.base]).stdout), // tracked: working tree vs base
    ...lines(git(["ls-files", "--others", "--exclude-standard"]).stdout), // untracked, not ignored
  ])].sort();
  const srcDiffersFromBase = worktreeDiff.filter(isTestRelevantPath);
  const nonSrcDiff = worktreeDiff.filter((f) => !srcDiffersFromBase.includes(f));
  log.push(`Arbeitsbaum gegen ${args.base}: ${worktreeDiff.length} Dateien, davon testrelevant ${srcDiffersFromBase.length}`);

  const test = args.runTests ? runVitest(args, log) : { status: "skipped", note: "übersprungen (--skip-test)" };
  const red = test.status === "ran" ? test.red : [];
  const relevantFiles = relevantFilesFor(red);
  const diffFiles = diffFilesFor(red);

  // PR branch
  const branchRef = `origin/${branch}`;
  const branchStat = lines(git(["diff", "--stat=400,300", `${args.base}...${branchRef}`]).stdout);
  const branchFiles = nameOnly(args.base, branchRef);
  const branchRelevantDiff = diffFiles.length ? lines(git(["diff", `${args.base}...${branchRef}`, "--", ...diffFiles]).stdout) : [];
  log.push(`#${args.pr}: ${branchFiles.length} Dateien, Diff an relevanten Dateien ohne package.json ${branchRelevantDiff.length} Zeilen`);

  let branchPackage = null;
  let bundles = false;
  if (branchFiles.includes("package.json")) {
    const shown = git(["show", `${branchRef}:package.json`]);
    const after = scriptsRunningVitest(shown.stdout);
    const before = scriptsRunningVitest(readFileSync(join(root, "package.json"), "utf8"));
    const d = diffScripts(before.scripts, after.scripts);
    const newVitestScripts = [...d.added, ...d.changed].filter((s) => after.vitestScripts.includes(s));
    bundles = newVitestScripts.length > 0;
    branchPackage = {
      ...d,
      vitestScripts: after.vitestScripts,
      newVitestScripts,
      newDeps: newDependencies(before, after),
      newScriptBodies: [...d.added, ...d.changed].map((s) => `"${s}": ${JSON.stringify(after.scripts[s])}`),
    };
    log.push(`git show ${branchRef}:package.json: Skripte +${d.added.length} ~${d.changed.length} -${d.removed.length}; vitest-Skripte neu: ${newVitestScripts.join(", ") || "keine"}`);
  }

  const classification = red.map((c) => ({ ...c, ...classifyCase(c, branchFiles, bundles) }));
  const covered = classification.filter((c) => c.fixes === "möglich").length;
  const summary = { covered, uncovered: classification.length - covered };

  // Fix branch
  const fixRef = `origin/${args.fixBranch}`;
  const fixStat = lines(git(["diff", "--stat=400,300", `${args.base}...${fixRef}`]).stdout);
  const fixFiles = nameOnly(args.base, fixRef);
  const alwaysCheck = ["src/services/workout/setNotes.ts", "src/services/backup/photoBackupService.ts"];
  const fixRelevantFiles = fixFiles.filter((f) => relevantFiles.includes(f) || alwaysCheck.includes(f));
  const fixTouchesPhotoService = fixFiles.includes("src/services/backup/photoBackupService.ts");
  const setNotesDiff = fixFiles.includes("src/services/workout/setNotes.ts")
    ? git(["diff", `${args.base}...${fixRef}`, "--", "src/services/workout/setNotes.ts"]).stdout
    : null;
  const fixSetNotesEslintDisable = setNotesDiff === null ? null : diffHasEslintDisable(setNotesDiff);
  log.push(`${args.fixBranch}: ${fixFiles.length} Dateien, relevant ${fixRelevantFiles.length}`);

  const report = {
    date: new Date().toISOString().slice(0, 10),
    cwd: root.replace(/\\/g, "/"),
    head, base: args.base, baseSha, pr: args.pr, branch, branchSource, fixBranch: args.fixBranch,
    test, srcDiffersFromBase, nonSrcDiff, relevantFiles, diffFiles,
    branchStat, branchFiles, branchRelevantDiff, branchPackage,
    classification, summary,
    fixStat, fixFiles, fixRelevantFiles, fixTouchesPhotoService, fixSetNotesEslintDisable,
    log,
  };

  const outPath = resolve(root, args.out);
  mkdirSync(dirname(outPath), { recursive: true });
  writeFileSync(outPath, renderMarkdown(report), "utf8");
  writeFileSync(outPath.replace(/\.md$/, ".json"), JSON.stringify(report, null, 2), "utf8");
  console.log(renderMarkdown(report));
  console.log(`\nGeschrieben: ${outPath} (+ .json)`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    main();
  } catch (err) {
    console.error(err instanceof Error ? err.message : String(err));
    process.exit(1);
  }
}
