#!/usr/bin/env node
/**
 * RED Fit — one-command check: does the .gitattributes of a PR branch cause a
 * mass diff through line-ending normalisation, and is its `test:selftests` green?
 *
 *   node tools/pr-gitattributes-massendiff.mjs [--branch claude/fuenfzig] [--base origin/main]
 *        [--out .red-loop-anhang/pr20-gitattributes.gemessen.md]
 *        [--no-fetch] [--skip-selftests] [--test-timeout <min>] [--keep] [--check]
 *
 * Sequence (per Auftrag «#20: .gitattributes auf Massen-Diff prüfen»):
 *   1. git worktree list               → leftovers reported; only our own path under
 *                                        artifacts/pr-worktrees/ is removed.
 *   2. git fetch origin --prune        (unless --no-fetch)
 *   3. git show origin/<branch>:.gitattributes → rules parsed: does any rule
 *      normalise (text, text=auto, eol=lf, eol=crlf) or switch it off (-text, binary)?
 *      A missing file is reported as «nicht vorhanden», not as an error.
 *   4. git show origin/<branch>:package.json vs base → new/changed scripts, the
 *      command behind test:selftests, new dependencies (decides junction vs npm ci).
 *   5. THIS folder (the existing checkout): core.autocrlf and `git ls-files --eol`,
 *      counting files stored LF in the index but CRLF in the working tree — in total
 *      and without vendor/. That is the number that shows up as «geändert» after the
 *      .gitattributes is adopted into an existing Windows folder.
 *   6. Sparse cone worktree (src, public, tools + root files, never vendor/) of
 *      origin/<branch>: `git status --porcelain` count, `git diff --stat` summary,
 *      `git ls-files --eol` w/crlf count. That is the «frisch ausgecheckt» number.
 *   7. `npm run test:selftests` in the worktree (node_modules via junction when the
 *      dependencies did not change, otherwise npm ci), bounded by --test-timeout.
 *      Pass/fail counts are parsed from the node --test / vitest output.
 *   8. node_modules link removed, `git worktree remove --force`, `git worktree prune`,
 *      `git worktree list` again. Never merge, never push, never checkout here.
 *
 * Decision: rule does not normalise + 0 changed files fresh + selftests green
 *   → «übernehmen» (with the hint: check out fresh once after adopting);
 *   anything else measured → «umbauen»; selftests not run → «offen».
 *
 * Pure helpers are exported and covered by tools/pr-gitattributes-massendiff.selftest.mjs.
 */
import { spawnSync } from "node:child_process";
import {
  existsSync, lstatSync, mkdirSync, readFileSync, readlinkSync, rmdirSync, symlinkSync, unlinkSync, writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const WORKTREE_DIR = join(root, "artifacts", "pr-worktrees");

export const DEFAULTS = Object.freeze({
  branch: "claude/fuenfzig",
  base: "origin/main",
  out: ".red-loop-anhang/pr20-gitattributes.gemessen.md",
  testTimeoutMin: 10,
  script: "test:selftests",
});

/** Cone for the disposable worktree; vendor/, sources/, docs/ are never inside. */
export const SPARSE_DIRS = Object.freeze(["src", "public", "tools"]);

// ---------------------------------------------------------------- pure helpers

export function parseArgs(argv) {
  const args = { ...DEFAULTS, fetch: true, runSelftests: true, keep: false, check: false };
  const needValue = (flag, i) => {
    const v = argv[i + 1];
    if (v === undefined || v.startsWith("--")) throw new Error(`Usage: ${flag} needs a value`);
    return v;
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    switch (a) {
      case "--branch": args.branch = needValue(a, i++); break;
      case "--base": args.base = needValue(a, i++); break;
      case "--out": args.out = needValue(a, i++); break;
      case "--script": args.script = needValue(a, i++); break;
      case "--test-timeout": args.testTimeoutMin = Number(needValue(a, i++)); break;
      case "--no-fetch": args.fetch = false; break;
      case "--skip-selftests": args.runSelftests = false; break;
      case "--keep": args.keep = true; break;
      case "--check": args.check = true; break;
      default: throw new Error(`Usage: unknown argument ${a}`);
    }
  }
  if (!Number.isFinite(args.testTimeoutMin) || args.testTimeoutMin <= 0) {
    throw new Error("Usage: --test-timeout needs a positive number of minutes");
  }
  return args;
}

export function lines(text) {
  return (text ?? "").split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
}

/**
 * Parses .gitattributes text. Each rule: pattern + attributes. Classification:
 *   normalizes  — any rule sets `text`, `text=auto`, `eol=lf` or `eol=crlf`
 *                 (git may rewrite line endings on checkout/commit)
 *   disables    — any rule sets `-text` or `binary` (git never converts)
 * `null` text means the file does not exist in the branch.
 */
export function classifyGitattributes(text) {
  if (text === null || text === undefined) {
    return { present: false, rules: [], normalizes: false, disables: false, verdict: "nicht vorhanden" };
  }
  const rules = [];
  for (const raw of (text ?? "").split(/\r?\n/)) {
    const line = raw.replace(/#.*$/, "").trim();
    if (!line) continue;
    const parts = line.split(/\s+/);
    const pattern = parts[0];
    const attrs = parts.slice(1);
    const normalizing = attrs.filter((a) => a === "text" || a.startsWith("text=") || a.startsWith("eol="));
    const disabling = attrs.filter((a) => a === "-text" || a === "binary" || a === "!text");
    rules.push({ pattern, attrs, normalizing, disabling });
  }
  const normalizes = rules.some((r) => r.normalizing.length > 0);
  const disables = rules.some((r) => r.disabling.length > 0);
  const verdict = rules.length === 0
    ? "leer (keine Regel)"
    : normalizes
      ? "normalisiert Zeilenenden"
      : disables
        ? "keine Normalisierung (Umwandlung abgeschaltet)"
        : "keine Zeilenenden-Regel";
  return { present: true, rules, normalizes, disables, verdict };
}

/**
 * `git ls-files --eol` output → counts. Lines look like
 *   i/lf    w/crlf   attr/text=auto   	src/App.tsx
 *   i/-text w/-text  attr/-text       	vendor/x.png
 * A file counts as «würde als geändert erscheinen» when the index says lf and the
 * working tree says crlf (or the other way round). Grouped by top directory so
 * vendor/ can be reported separately.
 */
export function countEol(text) {
  const result = {
    total: 0, indexLfWorkCrlf: 0, indexCrlfWorkLf: 0, workCrlf: 0, mixed: 0,
    byTopDir: {}, withoutVendor: 0,
  };
  for (const line of lines(text)) {
    const m = line.match(/^i\/(\S+)\s+w\/(\S+)\s+attr\/(\S*)\s+(.+)$/);
    if (!m) continue;
    const [, index, work, , file] = m;
    result.total += 1;
    const top = file.includes("/") ? file.slice(0, file.indexOf("/")) : "(root)";
    const bump = (key) => {
      result[key] += 1;
      result.byTopDir[top] ??= { indexLfWorkCrlf: 0, indexCrlfWorkLf: 0, workCrlf: 0, mixed: 0 };
      result.byTopDir[top][key] += 1;
    };
    if (work === "crlf") bump("workCrlf");
    if (work === "mixed" || index === "mixed") bump("mixed");
    if (index === "lf" && work === "crlf") {
      bump("indexLfWorkCrlf");
      if (top !== "vendor") result.withoutVendor += 1;
    }
    if (index === "crlf" && work === "lf") bump("indexCrlfWorkLf");
  }
  result.wouldChange = result.indexLfWorkCrlf + result.indexCrlfWorkLf;
  return result;
}

/** `git status --porcelain` → count of modified / untracked entries. */
export function parseStatusPorcelain(text) {
  const entries = (text ?? "").split(/\r?\n/).filter((l) => l.length >= 3);
  const untracked = entries.filter((l) => l.startsWith("??")).length;
  return { total: entries.length, untracked, tracked: entries.length - untracked };
}

/** Last line of `git diff --stat` → { files, insertions, deletions }. Empty → zeros. */
export function parseDiffStatSummary(text) {
  const last = lines(text).at(-1) ?? "";
  const files = Number((last.match(/(\d+) files? changed/) ?? [])[1] ?? 0);
  const insertions = Number((last.match(/(\d+) insertions?\(\+\)/) ?? [])[1] ?? 0);
  const deletions = Number((last.match(/(\d+) deletions?\(-\)/) ?? [])[1] ?? 0);
  return { files, insertions, deletions, summary: last };
}

/** Scripts added or changed in `next` compared with `prev` (both package.json objects). */
export function diffScripts(prev, next) {
  const a = prev?.scripts ?? {};
  const b = next?.scripts ?? {};
  const added = Object.keys(b).filter((k) => !(k in a)).map((k) => ({ name: k, command: b[k] }));
  const changed = Object.keys(b).filter((k) => k in a && a[k] !== b[k])
    .map((k) => ({ name: k, before: a[k], command: b[k] }));
  const removed = Object.keys(a).filter((k) => !(k in b));
  return { added, changed, removed };
}

/** Dependencies (both kinds) new or with another version in `next`. */
export function diffDependencies(prev, next) {
  const out = [];
  for (const kind of ["dependencies", "devDependencies"]) {
    const a = prev?.[kind] ?? {};
    const b = next?.[kind] ?? {};
    for (const [name, version] of Object.entries(b)) {
      if (!(name in a)) out.push({ kind, name, version, change: "neu" });
      else if (a[name] !== version) out.push({ kind, name, version, before: a[name], change: "geändert" });
    }
  }
  return out;
}

/** True when a script command (directly) runs vitest. `npm run test` is followed one level via `scripts`. */
export function scriptRunsVitest(command, scripts = {}, depth = 0) {
  if (!command || depth > 3) return false;
  if (/\bvitest\b/.test(command)) return true;
  const re = /npm\s+(?:run\s+)?([\w:.-]+)/g;
  let m;
  while ((m = re.exec(command)) !== null) {
    const name = m[1];
    if (scripts[name] && scriptRunsVitest(scripts[name], scripts, depth + 1)) return true;
  }
  return false;
}

/**
 * node --test (TAP/spec) and vitest output → { pass, fail, green }.
 *   node:  "# pass 201" / "# fail 0"   or spec: "ℹ pass 201" / "ℹ fail 0"
 *   vitest: "Tests  256 passed | 6 failed (262)" or "Tests  262 passed (262)"
 * Several runners in one output are summed. `exitCode` 0 is required for green.
 */
export function parseTestSummary(output, exitCode = 0) {
  const text = output ?? "";
  let pass = 0;
  let fail = 0;
  let found = false;
  for (const m of text.matchAll(/^[#ℹ]\s*pass\s+(\d+)/gmu)) { pass += Number(m[1]); found = true; }
  for (const m of text.matchAll(/^[#ℹ]\s*fail\s+(\d+)/gmu)) { fail += Number(m[1]); found = true; }
  for (const m of text.matchAll(/Tests\s+(?:(\d+)\s+failed\s*\|\s*)?(\d+)\s+passed(?:\s*\|\s*(\d+)\s+failed)?/g)) {
    pass += Number(m[2]);
    fail += Number(m[1] ?? m[3] ?? 0);
    found = true;
  }
  return { pass, fail, found, green: exitCode === 0 && fail === 0 && found };
}

/**
 * «übernehmen» only when all three measured facts are clean; «offen» when the
 * selftests did not run (timeout, missing script, skipped); otherwise «umbauen».
 */
export function decide({ normalizes, present, freshChanged, freshStatus = "ok", selftests }) {
  const measured = []; // facts against adoption
  const open = [];     // measurements that did not happen (tooling, time)
  if (!present) measured.push(".gitattributes im Branch nicht vorhanden");
  if (normalizes) measured.push("Regel normalisiert Zeilenenden (text/eol)");
  if (freshStatus !== "ok") open.push(`frischer Checkout nicht gemessen (${freshStatus})`);
  else if (freshChanged > 0) measured.push(`frischer Checkout zeigt ${freshChanged} geänderte Dateien`);
  const status = selftests?.status ?? "not-run";
  if (status === "ran") {
    if (!selftests.green) measured.push(`${selftests.script} rot (${selftests.pass} grün / ${selftests.fail} rot, exit ${selftests.exitCode})`);
  } else if (status === "missing-script") {
    measured.push(`Skript ${selftests?.script ?? "test:selftests"} fehlt im Branch`);
  } else {
    open.push(`Selbsttests nicht gelaufen (${status})`);
  }
  const reasons = [...measured, ...open];
  if (measured.length > 0) return { verdict: "umbauen", reasons };
  if (open.length > 0) return { verdict: "offen", reasons };
  return { verdict: "übernehmen", reasons };
}

export function formatDuration(ms) {
  if (!Number.isFinite(ms) || ms <= 0) return "0 s";
  if (ms < 60_000) return `${Math.round(ms / 1000)} s`;
  return `${(ms / 60_000).toFixed(1).replace(".", ",")} min`;
}

const cell = (v) => String(v ?? "–").replace(/\|/g, "\\|").replace(/\r?\n/g, " ");

export function renderMarkdown(d) {
  const ga = d.gitattributes;
  const out = [];
  out.push(`# #20 .gitattributes — Massen-Diff und Selbsttests (gemessen)`, "");
  out.push(`Datum: ${d.date} · Branch: \`${d.branch}\` (${d.head ?? "?"}) · Basis: \`${d.base}\` · Git: ${d.gitVersion ?? "?"}`, "");
  out.push(`## Entscheidung: **${d.decision.verdict}**`, "");
  if (d.decision.reasons.length) for (const r of d.decision.reasons) out.push(`- ${r}`);
  else out.push("- Regel schaltet Umwandlung ab, frischer Checkout ohne Änderungen, Selbsttests grün. Nach Übernahme einmal frisch auschecken.");
  out.push("", "## 1. Inhalt der .gitattributes", "");
  if (!ga.present) out.push("Nicht vorhanden im Branch.");
  else {
    out.push("```gitattributes", ...(d.gitattributesText ?? "").split(/\r?\n/), "```", "");
    out.push(`Bewertung: **${ga.verdict}**. Regeln: ${ga.rules.length}; normalisierend: ${ga.rules.filter((r) => r.normalizing.length).map((r) => `\`${r.pattern} ${r.normalizing.join(" ")}\``).join(", ") || "keine"}; abschaltend: ${ga.rules.filter((r) => r.disabling.length).map((r) => `\`${r.pattern} ${r.disabling.join(" ")}\``).join(", ") || "keine"}.`);
  }
  out.push("", "## 2. package.json gegenüber Basis", "");
  const ps = d.packageDiff;
  if (!ps) out.push("Nicht gelesen.");
  else {
    out.push(`Neue Skripte: ${ps.scripts.added.length ? ps.scripts.added.map((s) => `\`${s.name}\` = \`${s.command}\``).join("; ") : "keine"}`);
    out.push(`Geänderte Skripte: ${ps.scripts.changed.length ? ps.scripts.changed.map((s) => `\`${s.name}\``).join(", ") : "keine"} · Entfernt: ${ps.scripts.removed.join(", ") || "keine"}`);
    out.push(`Neue/geänderte Dependencies: ${ps.dependencies.length ? ps.dependencies.map((x) => `${x.name} ${x.version} (${x.change})`).join(", ") : "keine"}`);
    out.push(`\`${d.script}\` ruft vitest mit auf: ${ps.runsVitest ? "ja" : "nein"}`);
  }
  out.push("", "## 3. Bestehender Ordner (dieser Checkout)", "");
  const ex = d.existing;
  out.push("| Messung | Wert |", "|---|---|");
  out.push(`| core.autocrlf | ${cell(ex.autocrlf || "(nicht gesetzt)")} |`);
  out.push(`| Dateien gesamt (ls-files --eol) | ${ex.eol.total} |`);
  out.push(`| Index lf, Arbeitsbaum crlf (würden als geändert erscheinen) | **${ex.eol.indexLfWorkCrlf}** |`);
  out.push(`| davon ohne vendor/ | **${ex.eol.withoutVendor}** |`);
  out.push(`| Index crlf, Arbeitsbaum lf | ${ex.eol.indexCrlfWorkLf} |`);
  out.push(`| gemischte Zeilenenden | ${ex.eol.mixed} |`);
  const dirs = Object.entries(ex.eol.byTopDir).filter(([, v]) => v.indexLfWorkCrlf > 0).sort((a, b) => b[1].indexLfWorkCrlf - a[1].indexLfWorkCrlf).slice(0, 8);
  if (dirs.length) out.push("", "Nach Ordner (Index lf / Arbeitsbaum crlf): " + dirs.map(([k, v]) => `\`${k}/\` ${v.indexLfWorkCrlf}`).join(", "));
  out.push("", "## 4. Frischer Sparse-Checkout (ohne vendor/)", "");
  const fr = d.fresh;
  if (fr.status !== "ok") out.push(`Nicht gemessen: ${fr.status} — ${cell(fr.note)}`);
  else {
    out.push("| Messung | Wert |", "|---|---|");
    out.push(`| Cone | ${SPARSE_DIRS.join(", ")} + Root-Dateien · vendor/ vorhanden: ${fr.vendorPresent ? "JA (Fehler)" : "nein"} · .gitattributes vorhanden: ${fr.gitattributesPresent ? "ja" : "nein"} |`);
    out.push(`| git status --porcelain Einträge | **${fr.status_.total}** (davon untracked ${fr.status_.untracked}) |`);
    out.push(`| git diff --stat | ${cell(fr.diffStat.summary || "(leer)")} |`);
    out.push(`| ls-files --eol: Arbeitsbaum crlf | ${fr.eol.workCrlf} · Index lf / Arbeitsbaum crlf: ${fr.eol.indexLfWorkCrlf} |`);
  }
  out.push("", `## 5. \`npm run ${d.script}\` im Worktree`, "");
  const st = d.selftests;
  out.push(`Status: **${st.status}**${st.status === "ran" ? ` — ${st.green ? "GRÜN" : "ROT"}, ${st.pass} grün / ${st.fail} rot, exit ${st.exitCode}, ${formatDuration(st.durationMs)}` : ""}`);
  if (st.install) out.push(`node_modules: ${st.install}`);
  if (st.note) out.push(`Hinweis: ${cell(st.note)}`);
  if (st.tail?.length) out.push("", "```text", ...st.tail, "```");
  out.push("", "## 6. Aufräumen", "");
  out.push(`Worktree entfernt: ${d.cleanup.removed ? "ja" : "NEIN"}${d.cleanup.note ? ` — ${cell(d.cleanup.note)}` : ""}`);
  out.push(`git worktree list danach: ${d.cleanup.listAfter.length} Einträge`);
  for (const l of d.cleanup.listAfter) out.push(`- \`${l}\``);
  if (d.leftovers.length) { out.push("", "Fremde Worktrees vor dem Lauf (nicht angefasst):"); for (const l of d.leftovers) out.push(`- \`${l}\``); }
  out.push("", "## Protokoll", "", ...d.log.map((l) => `- ${cell(l)}`), "");
  out.push("Kein merge, kein push, kein checkout im Projektordner.");
  return out.join("\n");
}

// ---------------------------------------------------------------- process helpers

function run(cmd, args, options = {}) {
  const result = spawnSync(cmd, args, {
    cwd: options.cwd ?? root,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    stdio: "pipe",
    shell: options.shell ?? false,
    env: options.env,
    ...(options.timeout ? { timeout: options.timeout } : {}),
  });
  return {
    ok: result.status === 0,
    status: result.status ?? -1,
    pid: result.pid,
    stdout: (result.stdout ?? "").toString(),
    stderr: (result.stderr ?? "").toString(),
    error: result.error,
    timedOut: result.error?.code === "ETIMEDOUT",
  };
}
const git = (args, options) => run("git", args, options);

function isOwnWorktreePath(path) {
  const fold = (p) => (process.platform === "win32" ? p.toLowerCase() : p);
  const n = fold(resolve(path)).replace(/\\/g, "/");
  const b = fold(resolve(WORKTREE_DIR)).replace(/\\/g, "/");
  return n === b || n.startsWith(`${b}/`);
}

function linkNodeModules(worktreePath) {
  const source = join(root, "node_modules");
  const target = join(worktreePath, "node_modules");
  if (!existsSync(source) || existsSync(target)) return false;
  try {
    symlinkSync(source, target, process.platform === "win32" ? "junction" : "dir");
    return true;
  } catch { return false; }
}

function unlinkNodeModules(worktreePath) {
  const target = join(worktreePath, "node_modules");
  const source = resolve(join(root, "node_modules"));
  let isLink = false;
  try { isLink = lstatSync(target).isSymbolicLink(); } catch { return; }
  if (!isLink) { try { isLink = resolve(readlinkSync(target)) === source; } catch { /* real dir */ } }
  if (!isLink) return;
  try { if (process.platform === "win32") rmdirSync(target); else unlinkSync(target); } catch { /* gone */ }
}

function readJsonSafe(text) {
  try { return JSON.parse(text); } catch { return null; }
}

// ---------------------------------------------------------------- main

function main(argv) {
  const args = parseArgs(argv);
  const log = [];
  const data = {
    date: new Date().toISOString().slice(0, 10), branch: args.branch, base: args.base, script: args.script,
    log, leftovers: [], cleanup: { removed: false, note: "", listAfter: [] },
    fresh: { status: "not-run", note: "" }, selftests: { status: "not-run", script: args.script },
    existing: { autocrlf: "", eol: countEol("") },
  };
  const ref = `origin/${args.branch}`;
  data.gitVersion = lines(git(["--version"]).stdout)[0] ?? null;

  // 1. leftovers
  const listBefore = lines(git(["worktree", "list", "--porcelain"]).stdout)
    .filter((l) => l.startsWith("worktree ")).map((l) => l.slice(9));
  for (const wt of listBefore) {
    if (isOwnWorktreePath(wt)) {
      const r = git(["worktree", "remove", "--force", wt]);
      log.push(`Eigener Rest ${wt}: ${r.ok ? "entfernt" : `nicht entfernt (${r.stderr.trim()})`}`);
    } else if (resolve(wt) !== resolve(root)) data.leftovers.push(wt);
  }
  git(["worktree", "prune"]);
  if (args.check) {
    console.log(JSON.stringify({ git: data.gitVersion, worktrees: listBefore, node: process.version }, null, 2));
    return 0;
  }

  // 2. fetch
  if (args.fetch) {
    const f = git(["fetch", "origin", "--prune"]);
    log.push(`git fetch origin --prune: ${f.ok ? "ok" : `FEHLER ${f.stderr.trim()}`}`);
  } else log.push("fetch übersprungen (--no-fetch)");
  const head = git(["rev-parse", "--short", ref]);
  if (!head.ok) {
    log.push(`Branch ${ref} fehlt: ${head.stderr.trim()}`);
    data.gitattributes = classifyGitattributes(null);
    data.decision = { verdict: "offen", reasons: [`Branch ${ref} nicht vorhanden`] };
    writeReport(args, data);
    return 1;
  }
  data.head = head.stdout.trim();
  data.behindBase = Number(lines(git(["rev-list", "--count", `${ref}..${args.base}`]).stdout)[0] ?? 0);
  log.push(`${ref} = ${data.head}, ${data.behindBase} Commits hinter ${args.base}`);

  // 3. .gitattributes
  const show = git(["show", `${ref}:.gitattributes`]);
  data.gitattributesText = show.ok ? show.stdout : null;
  data.gitattributes = classifyGitattributes(show.ok ? show.stdout : null);
  log.push(`.gitattributes: ${data.gitattributes.verdict}`);

  // 4. package.json
  const pkgNext = readJsonSafe(git(["show", `${ref}:package.json`]).stdout);
  const pkgBase = readJsonSafe(git(["show", `${args.base}:package.json`]).stdout);
  if (pkgNext && pkgBase) {
    const scripts = diffScripts(pkgBase, pkgNext);
    const dependencies = diffDependencies(pkgBase, pkgNext);
    data.packageDiff = {
      scripts, dependencies, runsVitest: scriptRunsVitest(pkgNext.scripts?.[args.script], pkgNext.scripts),
      scriptCommand: pkgNext.scripts?.[args.script] ?? null,
    };
    log.push(`package.json: ${scripts.added.length} neue Skripte, ${dependencies.length} Dependency-Änderungen, ${args.script} = ${data.packageDiff.scriptCommand ?? "FEHLT"}`);
  } else log.push("package.json nicht lesbar (Branch oder Basis)");

  // 5. existing folder
  data.existing.autocrlf = git(["config", "--get", "core.autocrlf"]).stdout.trim();
  data.existing.eol = countEol(git(["ls-files", "--eol"]).stdout);
  log.push(`Bestehender Ordner: autocrlf=${data.existing.autocrlf || "(leer)"}, ${data.existing.eol.indexLfWorkCrlf} Dateien i/lf w/crlf (ohne vendor/: ${data.existing.eol.withoutVendor})`);

  // 6. sparse worktree
  mkdirSync(WORKTREE_DIR, { recursive: true });
  const wt = join(WORKTREE_DIR, "pr20-gitattributes");
  const fresh = data.fresh;
  const add = git(["worktree", "add", "--no-checkout", "--detach", wt, ref]);
  if (!add.ok) {
    fresh.status = "worktree-failed"; fresh.note = add.stderr.trim();
    log.push(`worktree add fehlgeschlagen: ${fresh.note}`);
  }
  try {
    if (add.ok) {
      git(["sparse-checkout", "init", "--cone"], { cwd: wt });
      const set = git(["sparse-checkout", "set", "--cone", ...SPARSE_DIRS], { cwd: wt });
      if (!set.ok) fresh.note += `sparse-checkout set: ${set.stderr.trim()}; `;
      const co = git(["checkout", "--quiet", "--detach", ref], { cwd: wt });
      if (!co.ok) fresh.note += `checkout: ${co.stderr.trim()}; `;
      if (!existsSync(join(wt, "package.json"))) {
        const populate = git(["read-tree", "-mu", "HEAD"], { cwd: wt });
        fresh.note += `read-tree -mu HEAD ${populate.ok ? "nachgeholt" : `fehlgeschlagen: ${populate.stderr.trim()}`}; `;
      }
      if (!existsSync(join(wt, "package.json"))) {
        fresh.status = "checkout-failed"; fresh.note += "kein package.json im Worktree";
      } else {
        fresh.vendorPresent = existsSync(join(wt, "vendor"));
        fresh.gitattributesPresent = existsSync(join(wt, ".gitattributes"));
        fresh.status_ = parseStatusPorcelain(git(["status", "--porcelain"], { cwd: wt }).stdout);
        fresh.diffStat = parseDiffStatSummary(git(["diff", "--stat"], { cwd: wt }).stdout);
        fresh.eol = countEol(git(["ls-files", "--eol"], { cwd: wt }).stdout);
        fresh.status = "ok";
        log.push(`Frischer Checkout: status ${fresh.status_.total} Einträge, diff --stat «${fresh.diffStat.summary || "leer"}», w/crlf ${fresh.eol.workCrlf}, vendor/ ${fresh.vendorPresent ? "VORHANDEN" : "fehlt (gut)"}`);

        // 7. selftests
        const st = data.selftests;
        if (!args.runSelftests) { st.status = "skipped"; log.push("Selbsttests übersprungen (--skip-selftests)"); }
        else if (!data.packageDiff?.scriptCommand) { st.status = "missing-script"; log.push(`Skript ${args.script} fehlt im Branch`); }
        else {
          const depsChanged = (data.packageDiff.dependencies.length > 0);
          let linked = false;
          if (!depsChanged) linked = linkNodeModules(wt);
          if (linked) st.install = "root node_modules verlinkt (Junction)";
          else {
            st.install = depsChanged ? "npm ci (Dependencies geändert)" : "npm ci (Junction nicht möglich)";
            log.push(`Selbsttests: ${st.install}`);
            const ci = run("npm", ["ci", "--no-audit", "--no-fund"], { cwd: wt, shell: process.platform === "win32", timeout: args.testTimeoutMin * 60_000 });
            if (!ci.ok) { st.status = ci.timedOut ? "timeout" : "install-failed"; st.note = lines(ci.stderr).slice(-3).join(" | "); }
          }
          if (st.status === "not-run") {
            const started = Date.now();
            const env = { ...process.env }; delete env.NODE_TEST_CONTEXT;
            const t = run("npm", ["run", args.script], { cwd: wt, shell: process.platform === "win32", timeout: args.testTimeoutMin * 60_000, env });
            st.durationMs = Date.now() - started;
            const output = `${t.stdout}\n${t.stderr}`;
            st.tail = lines(output).slice(-12);
            if (t.timedOut) {
              st.status = "timeout"; st.note = `Zeitlimit ${args.testTimeoutMin} min; auf Windows Reste im Task-Manager prüfen`;
              if (process.platform === "win32" && t.pid) run("taskkill", ["/PID", String(t.pid), "/T", "/F"]);
            } else {
              const summary = parseTestSummary(output, t.status);
              Object.assign(st, summary, { status: "ran", exitCode: t.status });
              if (!summary.found) st.note = "keine Zusammenfassung erkannt (pass/fail aus node --test oder vitest); Urteil nur aus Exit-Code";
              st.green = t.status === 0 && summary.fail === 0;
            }
            log.push(`Selbsttests: ${st.status}${st.status === "ran" ? ` ${st.green ? "GRÜN" : "ROT"} ${st.pass}/${st.pass + st.fail}, exit ${st.exitCode}, ${formatDuration(st.durationMs)}` : ""}`);
          }
        }
      }
    }
  } finally {
    // 8. cleanup
    if (add.ok) {
      unlinkNodeModules(wt);
      if (args.keep) { data.cleanup.note = "--keep: Worktree bleibt"; }
      else {
        const rm = git(["worktree", "remove", "--force", wt]);
        data.cleanup.removed = rm.ok;
        if (!rm.ok) data.cleanup.note = rm.stderr.trim();
      }
      git(["worktree", "prune"]);
    } else data.cleanup.removed = true;
    data.cleanup.listAfter = lines(git(["worktree", "list"]).stdout);
  }

  data.decision = decide({
    normalizes: data.gitattributes.normalizes,
    present: data.gitattributes.present,
    freshChanged: fresh.status === "ok" ? fresh.status_.tracked : 0,
    freshStatus: fresh.status,
    selftests: data.selftests,
  });
  writeReport(args, data);
  console.log(`\nEntscheidung: ${data.decision.verdict}${data.decision.reasons.length ? ` — ${data.decision.reasons.join("; ")}` : ""}`);
  return 0;
}

function writeReport(args, data) {
  const outPath = resolve(root, args.out);
  mkdirSync(dirname(outPath), { recursive: true });
  writeFileSync(outPath, renderMarkdown(data), "utf8");
  writeFileSync(outPath.replace(/\.md$/, ".json"), JSON.stringify(data, null, 2), "utf8");
  console.log(`Bericht: ${outPath}`);
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    process.exit(main(process.argv.slice(2)));
  } catch (err) {
    console.error(err.message);
    process.exit(2);
  }
}
