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
 *   6. Sparse cone worktree (SPARSE_DIRS + root files, never vendor/ as a whole) of
 *      origin/<branch>: `git status --porcelain`, split into «allein durch Zeilenenden»
 *      (path also listed i/lf w/crlf by `git ls-files --eol`) and «andere Ursache»;
 *      `git diff --stat` summary; .gitattributes present in the worktree and identical to
 *      `git show`; core.autocrlf with --show-origin; vendor/ files ON DISK outside the
 *      allowed subtree (`git ls-files -t`, only `H` entries — plain ls-files lists the
 *      sparse `S` entries too); paths the branch's selftests read outside tools/ that
 *      are missing in the cone. That is the «frisch ausgecheckt» number.
 *      `ls-files --eol` lines are split at the last TAB because the attr column may
 *      contain spaces (`attr/text eol=lf`) and `w/` is empty for skip-worktree files.
 *   7. `npm run test:selftests` in the worktree (node_modules via junction when the
 *      dependencies did not change, otherwise npm ci), bounded by --test-timeout.
 *      The limit kills the LIVE process tree (taskkill /T /F on Windows, process group
 *      on POSIX) — spawnSync's own timeout would only end the shell and orphan vitest.
 *      Pass/fail counts are parsed from the node --test / vitest output.
 *   8. node_modules link removed (link only, never a real directory; if the link is
 *      stuck the worktree is left standing instead of `remove --force` recursing into
 *      the real node_modules), `git worktree remove --force`, `git worktree prune`,
 *      `git worktree list` again. Never merge, never push, never checkout here.
 *
 *   --check additionally proves junction create/detect/remove on this machine.
 *
 * Decision: rule does not normalise + 0 line-ending changes fresh + selftests green
 *   → «übernehmen» (with the hint: check out fresh once after adopting);
 *   anything else measured → «umbauen»; selftests not run, .gitattributes missing in
 *   the worktree, changes not explained by line endings, vendor/ leaking into the
 *   cone, or selftests red only because cone paths are missing → «offen».
 *
 * Pure helpers are exported and covered by tools/pr-gitattributes-massendiff.selftest.mjs.
 */
import { spawn, spawnSync } from "node:child_process";
import {
  existsSync, lstatSync, mkdirSync, readFileSync, readlinkSync, realpathSync, rmdirSync, rmSync, symlinkSync,
  unlinkSync, writeFileSync,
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

/**
 * Cone for the disposable worktree. `vendor/` as a whole (8.8k files) and `sources/`
 * are never inside. The selftests under tools/ read a few paths outside src/public/tools,
 * so those are part of the cone — otherwise `test:selftests` is red for a tooling
 * reason, not because of #20:
 *   docs/      → cloudflare-deploy.selftest.mjs reads docs/CLOUDFLARE-DEPLOY.md
 *   src-tauri/ → native-shell.selftest.mjs reads src-tauri/tauri.conf.json
 *   vendor/opengym-upstream/frontend/src/lib → opengym-progression.selftest.mjs imports
 *              the 70 staged progression files (cone mode includes only this subtree and
 *              the direct files of its parents, not the rest of vendor/).
 */
export const SPARSE_DIRS = Object.freeze([
  "src", "public", "tools", "docs", "src-tauri", "vendor/opengym-upstream/frontend/src/lib",
]);

/** vendor/ files are allowed in the fresh checkout only under these prefixes. */
export const VENDOR_ALLOWED_PREFIXES = Object.freeze(
  SPARSE_DIRS.filter((d) => d.startsWith("vendor/")).map((d) => `${d}/`),
);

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
 * One line of `git ls-files --eol`:
 *   i/<eolinfo> <spaces> w/<eolinfo> <spaces> attr/<eolattr> <spaces> <TAB> <path>
 * The attribute column may contain spaces (`attr/text eol=lf`, per git-ls-files(1)),
 * and `w/` is empty for skip-worktree entries (sparse checkout, file not on disk).
 * Therefore the path is taken after the LAST tab, never via a whitespace regex.
 * Returns null for lines that are not ls-files output.
 */
export function parseEolLine(line) {
  const raw = (line ?? "").replace(/\r$/, "");
  const tab = raw.lastIndexOf("\t");
  if (tab < 0) return null;
  const file = raw.slice(tab + 1);
  const m = raw.slice(0, tab).trim().match(/^i\/(\S*)\s+w\/(\S*)\s+attr\/(.*)$/);
  if (!m || !file) return null;
  return { index: m[1], work: m[2], attr: m[3].trim(), file, onDisk: m[2] !== "" };
}

/**
 * `git ls-files --eol` output → counts. Lines look like
 *   i/lf    w/crlf   attr/text=auto   	src/App.tsx
 *   i/lf    w/crlf   attr/text eol=lf 	src/App.tsx
 *   i/-text w/-text  attr/-text       	vendor/x.png
 *   i/lf    w/       attr/            	vendor/skipped.js   (skip-worktree, not on disk)
 * A file counts as «würde als geändert erscheinen» when the index says lf and the
 * working tree says crlf (or the other way round). Grouped by top directory so
 * vendor/ can be reported separately. `total` includes skip-worktree entries,
 * `skipWorktree` says how many of them are not on disk.
 */
export function countEol(text) {
  const result = {
    total: 0, skipWorktree: 0, indexLfWorkCrlf: 0, indexCrlfWorkLf: 0, workCrlf: 0, mixed: 0,
    byTopDir: {}, withoutVendor: 0,
  };
  for (const line of (text ?? "").split(/\r?\n/)) {
    const e = parseEolLine(line);
    if (!e) continue;
    const { index, work, file } = e;
    result.total += 1;
    if (!e.onDisk) result.skipWorktree += 1;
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

/** `git status --porcelain` → count of modified / untracked entries plus the tracked paths. */
export function parseStatusPorcelain(text) {
  const entries = (text ?? "").split(/\r?\n/).filter((l) => l.length >= 3);
  const untracked = entries.filter((l) => l.startsWith("??")).length;
  const trackedPaths = entries.filter((l) => !l.startsWith("??")).map((l) => l.slice(3).trim());
  return { total: entries.length, untracked, tracked: entries.length - untracked, trackedPaths };
}

/**
 * Splits the modified tracked files of a fresh checkout into «allein durch Zeilenenden»
 * and «andere Ursache». A file counts as line-ending-only when `git ls-files --eol`
 * reports index lf / work crlf (or the reverse) for exactly that path.
 */
export function splitEolChanges(statusPaths, eolText) {
  const eolOnly = new Set();
  for (const line of (eolText ?? "").split(/\r?\n/)) {
    const e = parseEolLine(line);
    if (!e) continue;
    const { index, work, file } = e;
    if ((index === "lf" && work === "crlf") || (index === "crlf" && work === "lf")) eolOnly.add(file.trim());
  }
  const eol = [];
  const other = [];
  for (const p of statusPaths ?? []) (eolOnly.has(p) ? eol : other).push(p);
  return { eol: eol.length, other: other.length, otherPaths: other.slice(0, 20) };
}

/**
 * `git ls-files -t -- vendor` of the fresh checkout → vendor files ON DISK outside the
 * allowed subtree. Plain `git ls-files` ignores sparse-checkout and lists every index
 * entry (all ~8.8k vendor files) even when they are not checked out; only the `-t` tag
 * tells them apart: `H <path>` is cached and present, `S <path>` has the skip-worktree
 * bit (sparse, not on disk). Only non-`S` entries count. Lines without a tag (plain
 * `ls-files` output) are treated as present, so a wrong call can never hide a leak.
 */
export function vendorOutsideCone(lsFilesText, allowed = VENDOR_ALLOWED_PREFIXES) {
  let total = 0;
  let skipped = 0;
  const outside = [];
  for (const line of (lsFilesText ?? "").split(/\r?\n/)) {
    if (!line.trim()) continue;
    const m = line.match(/^([HSMRCK?!]) (.+)$/);
    const tag = m ? m[1] : "H";
    const file = (m ? m[2] : line).trim();
    total += 1;
    if (tag === "S") { skipped += 1; continue; }
    if (!allowed.some((p) => file.startsWith(p))) outside.push(file);
  }
  return { total, skipped, onDisk: total - skipped, outside: outside.length, sample: outside.slice(0, 5) };
}

/**
 * Paths a selftest reads outside its own file: `resolve(root|repoRoot, "<path>")`,
 * `new URL("../<path>", import.meta.url)` and relative imports that leave tools/.
 * Returned relative to the repo root, so the fresh cone can be checked against them.
 */
export function selftestExternalPaths(source) {
  const out = new Set();
  for (const m of (source ?? "").matchAll(/resolve\(\s*(?:root|repoRoot)\s*,\s*["']([^"']+)["']/g)) out.add(m[1]);
  for (const m of (source ?? "").matchAll(/new URL\(\s*["']\.\.\/([^"']+)["']\s*,\s*import\.meta\.url/g)) out.add(m[1]);
  for (const m of (source ?? "").matchAll(/from\s+["']\.\.\/([^"']+)["']/g)) out.add(m[1]);
  return [...out].filter((p) => !p.startsWith("tools/"));
}

/** Which of the required paths are missing in the fresh worktree (by `existsSync`). */
export function missingInCone(required, exists) {
  return (required ?? []).filter((p) => !exists(p));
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
export function decide({
  normalizes, present, freshChanged, freshOther = 0, freshStatus = "ok", gitattributesPresent = true,
  vendorOutside = 0, selftests,
}) {
  const measured = []; // facts against adoption
  const open = [];     // measurements that did not happen (tooling, time)
  if (!present) measured.push(".gitattributes im Branch nicht vorhanden");
  if (normalizes) measured.push("Regel normalisiert Zeilenenden (text/eol)");
  if (freshStatus !== "ok") open.push(`frischer Checkout nicht gemessen (${freshStatus})`);
  else {
    if (!gitattributesPresent) open.push("frischer Checkout ohne .gitattributes gemessen (Datei fehlt im Worktree, Messung ungültig)");
    else if (freshChanged > 0) measured.push(`frischer Checkout zeigt ${freshChanged} Dateien allein durch Zeilenenden geändert`);
    if (freshOther > 0) open.push(`${freshOther} geänderte Dateien im frischen Checkout nicht durch Zeilenenden erklärt (git diff --stat prüfen)`);
    if (vendorOutside > 0) open.push(`${vendorOutside} vendor/-Dateien ausserhalb des Cone im Worktree (Sparse-Checkout nicht gegriffen)`);
  }
  const status = selftests?.status ?? "not-run";
  if (status === "ran") {
    if (!selftests.green && selftests.missingPaths?.length) {
      open.push(`${selftests.script} rot, aber ${selftests.missingPaths.length} von Selbsttests gelesene Pfade fehlen im Cone (Werkzeuggrund, nicht #20): ${selftests.missingPaths.slice(0, 3).join(", ")}`);
    } else if (!selftests.green) {
      measured.push(`${selftests.script} rot (${selftests.pass} grün / ${selftests.fail} rot, exit ${selftests.exitCode})`);
    }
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
  out.push(`| core.autocrlf Herkunft (--show-origin) | ${cell(ex.autocrlfOrigin || "(nicht gesetzt)")} |`);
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
    out.push(`| Cone | ${SPARSE_DIRS.join(", ")} + Root-Dateien |`);
    out.push(`| vendor/-Einträge im Index (ls-files -t) | ${fr.vendor?.total ?? 0}, davon Sparse/nicht auf Platte (S): ${fr.vendor?.skipped ?? 0}, auf Platte (H): ${fr.vendor?.onDisk ?? 0} |`);
    out.push(`| vendor/-Dateien auf Platte ausserhalb des erlaubten Teilbaums | ${fr.vendor?.outside ?? 0}${fr.vendor?.outside ? ` — FEHLER, z. B. ${fr.vendor.sample.join(", ")} (per existsSync bestätigt: ${fr.vendor.sampleOnDisk ?? "?"} von ${fr.vendor.sample.length})` : ""} |`);
    out.push(`| .gitattributes im Worktree | ${fr.gitattributesPresent ? (fr.gitattributesMatches ? "ja, Inhalt = git show" : "ja, Inhalt WEICHT AB") : "NEIN (Messung ungültig)"} |`);
    out.push(`| core.autocrlf im Worktree (--show-origin) | ${cell(fr.autocrlfOrigin || "(nicht gesetzt)")} |`);
    out.push(`| git status --porcelain Einträge | **${fr.status_.total}** (davon untracked ${fr.status_.untracked}, tracked ${fr.status_.tracked}) |`);
    out.push(`| davon allein durch Zeilenenden | **${fr.split?.eol ?? 0}** |`);
    out.push(`| davon andere Ursache | ${fr.split?.other ?? 0}${fr.split?.other ? ` (${fr.split.otherPaths.join(", ")})` : ""} |`);
    out.push(`| git diff --stat | ${cell(fr.diffStat.summary || "(leer)")} |`);
    out.push(`| ls-files --eol: Einträge ${fr.eol.total} (davon Sparse/nicht auf Platte ${fr.eol.skipWorktree ?? 0}) | Arbeitsbaum crlf: ${fr.eol.workCrlf} · Index lf / Arbeitsbaum crlf: ${fr.eol.indexLfWorkCrlf} |`);
    if (fr.requiredPaths) {
      out.push(`| Von Selbsttests gelesene Pfade ausserhalb tools/ | ${fr.requiredPaths.length} geprüft, fehlend: ${fr.missingPaths.length}${fr.missingPaths.length ? ` — ${fr.missingPaths.join(", ")}` : ""} |`);
    }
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

/** Short synchronous commands (git) without a time limit. */
function run(cmd, args, options = {}) {
  const result = spawnSync(cmd, args, {
    cwd: options.cwd ?? root,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    stdio: "pipe",
    shell: false,
    env: options.env,
  });
  return {
    ok: result.status === 0,
    status: result.status ?? -1,
    stdout: (result.stdout ?? "").toString(),
    stderr: (result.stderr ?? "").toString(),
    error: result.error,
  };
}
const git = (args, options) => run("git", args, options);

/**
 * How to kill a whole process tree while it is still alive. Windows: `taskkill /T /F`
 * on the live cmd.exe pid takes npm, node and vitest with it. POSIX: the child is
 * spawned detached (own process group), so the negative pid kills the group.
 */
export function treeKillCommand(pid, platform = process.platform) {
  if (platform === "win32") return { cmd: "taskkill", args: ["/PID", String(pid), "/T", "/F"] };
  return { signal: "SIGKILL", target: -pid };
}

/**
 * Long-running commands (npm ci, npm run …) with a time limit that kills the tree.
 * `spawnSync` with `timeout` would only end the shell and leave node/vitest orphaned;
 * a `taskkill` afterwards hits a dead pid. Here the timer fires while the tree is alive,
 * kills it, and the promise resolves once the pipes close (or after a grace period).
 */
function runTree(cmd, args, { cwd, env, timeoutMs }) {
  const win = process.platform === "win32";
  return new Promise((done) => {
    let stdout = "";
    let stderr = "";
    let timedOut = false;
    let killNote = "";
    let settled = false;
    const child = spawn(cmd, args, {
      cwd, env, stdio: ["ignore", "pipe", "pipe"], shell: win, detached: !win, windowsHide: true,
    });
    const finish = (status, error) => {
      if (settled) return;
      settled = true;
      clearTimeout(timer);
      clearTimeout(grace);
      done({ ok: status === 0 && !timedOut, status, pid: child.pid, stdout, stderr, error, timedOut, killNote });
    };
    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (d) => { stdout += d; });
    child.stderr.on("data", (d) => { stderr += d; });
    let grace;
    const timer = setTimeout(() => {
      timedOut = true;
      killNote = killTree(child);
      // if orphans keep the pipes open, do not wait forever
      grace = setTimeout(() => finish(-1, new Error("ETIMEDOUT")), 10_000);
    }, timeoutMs);
    child.on("error", (err) => finish(-1, err));
    child.on("close", (code) => finish(code ?? -1, timedOut ? new Error("ETIMEDOUT") : undefined));
  });
}

function killTree(child) {
  const k = treeKillCommand(child.pid);
  if (k.cmd) {
    const r = spawnSync(k.cmd, k.args, { encoding: "utf8", stdio: "pipe", windowsHide: true });
    try { child.kill("SIGKILL"); } catch { /* already gone */ }
    return `${k.cmd} ${k.args.join(" ")}: ${r.status === 0 ? "Prozessbaum beendet" : `FEHLGESCHLAGEN (${(r.stderr || r.stdout || "").trim()}) — Task-Manager prüfen`}`;
  }
  try { process.kill(k.target, k.signal); return `kill ${k.signal} Prozessgruppe ${k.target}: beendet`; }
  catch (err) { try { child.kill("SIGKILL"); } catch { /* gone */ } return `kill Prozessgruppe fehlgeschlagen (${err.message})`; }
}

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

/**
 * True when `target` is a symlink or a Windows junction pointing at `source`.
 * lstat marks junctions as symbolic links under Node; as a second opinion the
 * resolved real path is compared, so a junction that lstat misses is still a link.
 * A real directory is never reported as a link.
 */
function isLinkTo(target, source) {
  let st;
  try { st = lstatSync(target); } catch { return { exists: false, link: false }; }
  if (st.isSymbolicLink()) return { exists: true, link: true, how: "lstat" };
  try { if (resolve(readlinkSync(target)) === resolve(source)) return { exists: true, link: true, how: "readlink" }; } catch { /* not a link */ }
  try {
    const real = realpathSync(target);
    if (resolve(real) !== resolve(target) && resolve(real) === realpathSync(source)) return { exists: true, link: true, how: "realpath" };
  } catch { /* real dir */ }
  return { exists: true, link: false };
}

/**
 * Removes only a link (never a real directory). Returns:
 *   "absent"  — nothing there · "removed" — link removed · "real-dir" — left alone ·
 *   "stuck"   — detected as link but still present after rmdir/unlink.
 */
function unlinkNodeModules(worktreePath) {
  const target = join(worktreePath, "node_modules");
  const source = join(root, "node_modules");
  const probe = isLinkTo(target, source);
  if (!probe.exists) return "absent";
  if (!probe.link) return "real-dir";
  try { if (process.platform === "win32") rmdirSync(target); else unlinkSync(target); } catch { /* checked below */ }
  return existsSync(target) ? "stuck" : "removed";
}

/**
 * `--check`: proves on this machine that a junction is created, detected as a link
 * and removed without touching the real directory. Runs under artifacts/pr-worktrees/.
 */
function junctionSelfCheck() {
  const base = join(WORKTREE_DIR, "junction-check");
  const real = join(base, "real");
  const link = join(base, "link");
  const marker = join(real, "marker.txt");
  const result = { ok: false, steps: [] };
  try {
    rmSync(base, { recursive: true, force: true });
    mkdirSync(real, { recursive: true });
    writeFileSync(marker, "junction self-check\n", "utf8");
    symlinkSync(real, link, process.platform === "win32" ? "junction" : "dir");
    const probe = isLinkTo(link, real);
    result.steps.push(`erkannt als Link: ${probe.link ? `ja (${probe.how})` : "NEIN"}`);
    result.steps.push(`lstat().isSymbolicLink(): ${lstatSync(link).isSymbolicLink()}`);
    if (process.platform === "win32") rmdirSync(link); else unlinkSync(link);
    result.steps.push(`Link entfernt: ${existsSync(link) ? "NEIN" : "ja"}`);
    result.steps.push(`echter Ordner unversehrt: ${existsSync(marker) ? "ja" : "NEIN (Marker weg)"}`);
    result.ok = probe.link && !existsSync(link) && existsSync(marker);
  } catch (err) {
    result.steps.push(`Fehler: ${err.message}`);
  } finally {
    rmSync(base, { recursive: true, force: true });
  }
  return result;
}

function readJsonSafe(text) {
  try { return JSON.parse(text); } catch { return null; }
}

// ---------------------------------------------------------------- main

async function main(argv) {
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
      const unlink = unlinkNodeModules(wt);
      if (unlink === "stuck") { log.push(`Eigener Rest ${wt}: Junction node_modules hängt, nicht entfernt (von Hand rmdir)`); continue; }
      const r = git(["worktree", "remove", "--force", wt]);
      log.push(`Eigener Rest ${wt}: ${r.ok ? "entfernt" : `nicht entfernt (${r.stderr.trim()})`} (node_modules: ${unlink})`);
    } else if (resolve(wt) !== resolve(root)) data.leftovers.push(wt);
  }
  git(["worktree", "prune"]);
  if (args.check) {
    const junction = junctionSelfCheck();
    const autocrlf = git(["config", "--show-origin", "--get", "core.autocrlf"]).stdout.trim();
    console.log(JSON.stringify({
      git: data.gitVersion, node: process.version, worktrees: listBefore,
      autocrlf: autocrlf || "(nicht gesetzt)", junction, sparseCone: SPARSE_DIRS,
    }, null, 2));
    if (!junction.ok) console.error("Junction-Selbstprüfung fehlgeschlagen: Lauf nur mit --keep starten und node_modules von Hand prüfen.");
    return junction.ok ? 0 : 1;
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
  data.existing.autocrlfOrigin = git(["config", "--show-origin", "--get", "core.autocrlf"]).stdout.trim();
  data.existing.eol = countEol(git(["ls-files", "--eol"]).stdout);
  log.push(`Bestehender Ordner: autocrlf=${data.existing.autocrlf || "(leer)"} [${data.existing.autocrlfOrigin || "nicht gesetzt"}], ${data.existing.eol.indexLfWorkCrlf} Dateien i/lf w/crlf (ohne vendor/: ${data.existing.eol.withoutVendor})`);

  // 6. sparse worktree
  mkdirSync(WORKTREE_DIR, { recursive: true });
  const wt = join(WORKTREE_DIR, "pr20-gitattributes");
  const fresh = data.fresh;
  let linked = false; // node_modules junction created by us → must be gone before worktree remove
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
        // -t: only `H` entries are on disk; `S` (skip-worktree) entries are the sparse rest
        fresh.vendor = vendorOutsideCone(git(["ls-files", "-t", "--", "vendor"], { cwd: wt }).stdout);
        fresh.vendor.sampleOnDisk = fresh.vendor.sample.filter((p) => existsSync(join(wt, p))).length;
        fresh.vendorPresent = fresh.vendor.outside > 0;
        fresh.gitattributesPresent = existsSync(join(wt, ".gitattributes"));
        fresh.gitattributesMatches = fresh.gitattributesPresent && data.gitattributesText !== null
          && readFileSync(join(wt, ".gitattributes"), "utf8").replace(/\r\n/g, "\n") === data.gitattributesText.replace(/\r\n/g, "\n");
        fresh.autocrlfOrigin = git(["config", "--show-origin", "--get", "core.autocrlf"], { cwd: wt }).stdout.trim();
        fresh.status_ = parseStatusPorcelain(git(["status", "--porcelain"], { cwd: wt }).stdout);
        fresh.diffStat = parseDiffStatSummary(git(["diff", "--stat"], { cwd: wt }).stdout);
        const eolText = git(["ls-files", "--eol"], { cwd: wt }).stdout;
        fresh.eol = countEol(eolText);
        fresh.split = splitEolChanges(fresh.status_.trackedPaths, eolText);
        // paths the branch's selftests read outside tools/ — must exist in the cone
        const selftestFiles = lines(git(["ls-tree", "--name-only", `${ref}:tools`]).stdout).filter((n) => n.endsWith(".selftest.mjs"));
        const required = new Set();
        for (const name of selftestFiles) for (const p of selftestExternalPaths(git(["show", `${ref}:tools/${name}`]).stdout)) required.add(p);
        fresh.requiredPaths = [...required].sort();
        fresh.missingPaths = missingInCone(fresh.requiredPaths, (p) => existsSync(join(wt, p)));
        fresh.status = "ok";
        log.push(`Frischer Checkout: status ${fresh.status_.total} Einträge (Zeilenenden ${fresh.split.eol}, andere ${fresh.split.other}), diff --stat «${fresh.diffStat.summary || "leer"}», w/crlf ${fresh.eol.workCrlf}, vendor/ ausserhalb Cone ${fresh.vendor.outside}, .gitattributes ${fresh.gitattributesPresent ? (fresh.gitattributesMatches ? "ok" : "WEICHT AB") : "FEHLT"}, autocrlf [${fresh.autocrlfOrigin || "nicht gesetzt"}], Selbsttest-Pfade fehlend ${fresh.missingPaths.length}`);

        // 7. selftests
        const st = data.selftests;
        st.missingPaths = fresh.missingPaths;
        if (!args.runSelftests) { st.status = "skipped"; log.push("Selbsttests übersprungen (--skip-selftests)"); }
        else if (!data.packageDiff?.scriptCommand) { st.status = "missing-script"; log.push(`Skript ${args.script} fehlt im Branch`); }
        else {
          const depsChanged = (data.packageDiff.dependencies.length > 0);
          if (!depsChanged) linked = linkNodeModules(wt);
          if (linked) st.install = "root node_modules verlinkt (Junction)";
          else {
            st.install = depsChanged ? "npm ci (Dependencies geändert)" : "npm ci (Junction nicht möglich)";
            log.push(`Selbsttests: ${st.install}`);
            const ci = await runTree("npm", ["ci", "--no-audit", "--no-fund"], { cwd: wt, timeoutMs: args.testTimeoutMin * 60_000 });
            if (!ci.ok) {
              st.status = ci.timedOut ? "timeout" : "install-failed";
              st.note = ci.timedOut ? `npm ci Zeitlimit ${args.testTimeoutMin} min; ${ci.killNote}` : lines(ci.stderr).slice(-3).join(" | ");
            }
          }
          if (st.status === "not-run") {
            const started = Date.now();
            const env = { ...process.env }; delete env.NODE_TEST_CONTEXT;
            const t = await runTree("npm", ["run", args.script], { cwd: wt, timeoutMs: args.testTimeoutMin * 60_000, env });
            st.durationMs = Date.now() - started;
            const output = `${t.stdout}\n${t.stderr}`;
            st.tail = lines(output).slice(-12);
            if (t.timedOut) {
              // the tree was killed while alive (see runTree); the note says whether that worked
              st.status = "timeout"; st.note = `Zeitlimit ${args.testTimeoutMin} min; ${t.killNote}`;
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
      const unlink = unlinkNodeModules(wt);
      log.push(`node_modules im Worktree: ${unlink}`);
      if (args.keep) { data.cleanup.note = "--keep: Worktree bleibt"; }
      else if (unlink === "stuck" || (linked && unlink === "real-dir")) {
        // Never let `worktree remove --force` recurse through a junction into the real node_modules.
        data.cleanup.note = `Junction node_modules konnte nicht sicher entfernt werden (${unlink}); Worktree bleibt stehen. Von Hand: rmdir "${join(wt, "node_modules")}" und dann git worktree remove --force "${wt}"`;
      } else {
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
    freshChanged: fresh.status === "ok" ? fresh.split.eol : 0,
    freshOther: fresh.status === "ok" ? fresh.split.other : 0,
    freshStatus: fresh.status,
    gitattributesPresent: fresh.status === "ok" ? fresh.gitattributesPresent && fresh.gitattributesMatches : true,
    vendorOutside: fresh.status === "ok" ? fresh.vendor.outside : 0,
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
  main(process.argv.slice(2)).then(
    (code) => process.exit(code),
    (err) => { console.error(err.message); process.exit(2); },
  );
}
