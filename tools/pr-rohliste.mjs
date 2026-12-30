#!/usr/bin/env node
/**
 * RED Fit — raw list of open PRs (or remote branches) compared against main.
 *
 * Run: node tools/pr-rohliste.mjs --check          (only: git version, gh, worktree list)
 *      node tools/pr-rohliste.mjs
 *      node tools/pr-rohliste.mjs --no-fetch --no-build --no-build-base --no-status
 *      node tools/pr-rohliste.mjs --base origin/main --out .red-loop-anhang/pr-rohliste.md
 *      node tools/pr-rohliste.mjs --no-build-base --only 18,11,20 --build-timeout 5
 *                                               (builds only the PRs rated «übernehmen»)
 *
 * What it does (read-only against GitHub, never merges/pushes/comments/deletes):
 *   1. git worktree list   → reports leftovers from earlier runs, removes only its own.
 *   2. git fetch --all --prune
 *   3. gh auth status      → gh pr list/view (PR list) or, as fallback,
 *                            refs/remotes/origin/* (clearly marked "Branch-Liste").
 *   4. per PR/branch: commits, age, `git diff --stat` (per-file lines + summary), file list, merge-tree conflicts
 *      (git < 2.38: fallback merge-base + shared file names = "möglicher Konflikt"),
 *      touched areas (src/, src/services/storage/ + migrations, vendor/, package*,
 *      .gitattributes), and whether another PR already contains all its commits.
 *      With --no-build the Prüflauf column says "nicht geprüft" or shows a foreign
 *      measurement from .red-loop-anhang/pr-build-messung.json with its source.
 *   4b. Zuordnung bestätigen: the expected PR → branch mapping from the owner's list
 *      (.red-loop-anhang/pr-zuordnung-erwartet.json, built-in default below) is compared
 *      with the real head branch. PR mode: headRefName from gh. Branch mode (no gh):
 *      `git log origin/<branch> -5` subjects for agent/*, feat/*, integration/*, claude/*
 *      and a hit only on an identical commit title; otherwise «nicht bestimmbar».
 *      Result per PR: bestätigt / korrigiert / ergänzt / nicht bestimmbar → section
 *      «Zuordnung PR → Branch» in the .md, field `mapping` in the .json.
 *   5. for conflict-free PRs touching src/ (or exactly the ones named via --only,
 *      e.g. the PRs rated «übernehmen»): sparse cone worktree (src, public, tools
 *      + root config files, never vendor/) and node tools/verify-local.mjs
 *      (typecheck → lint → test → build), bounded by --build-timeout (minutes,
 *      default 5). A timeout or a failed npm ci is reported as «nicht geprüft»,
 *      never as a build failure. The worktree is removed afterwards.
 *   6. same verification for the base (origin/main) unless --no-build-base.
 *   7. writes .red-loop-anhang/pr-rohliste.md + .json and appends a block to
 *      obsidian/08-STATUS-UND-TESTS.md unless --no-status.
 *
 * Builds reuse the root node_modules via junction/symlink when the PR does not
 * touch package.json / package-lock.json; otherwise npm ci runs in the worktree.
 * Always the branch head is built, never a file subset of a mixed PR.
 */
import { spawnSync } from "node:child_process";
import {
  appendFileSync, copyFileSync, existsSync, lstatSync, mkdirSync, readFileSync, readlinkSync, rmdirSync,
  symlinkSync, unlinkSync, writeFileSync,
} from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

export const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const WORKTREE_DIR = join(root, "artifacts", "pr-worktrees");
const DEFAULT_OUT = join(root, ".red-loop-anhang", "pr-rohliste.md");
const STATUS_FILE = join(root, "obsidian", "08-STATUS-UND-TESTS.md");
/**
 * Optional: build results measured elsewhere (e.g. by the owner), keyed by branch
 * name, so a --no-build run can still show them with their origin instead of "–".
 * Format: { "source": "Messung Besitzer 2026-12-29", "builds": { "<branch>": "<text>" } }
 */
const KNOWN_BUILDS_FILE = join(root, ".red-loop-anhang", "pr-build-messung.json");
/**
 * Expected PR → branch mapping (owner's list). Optional file; the built-in default
 * below is the same list, because .red-loop-anhang/ is untracked and may be missing.
 * Format: { "source": "Besitzerliste 2026-12-29",
 *           "expected": { "12": "agent/redfit-01", "17": null },
 *           "titles":   { "20": "<PR-Titel, nur für den Fallback ohne gh>" } }
 * A prefix is enough: "agent/redfit-01" matches "agent/redfit-01-opengym-training".
 */
const EXPECTED_MAPPING_FILE = join(root, ".red-loop-anhang", "pr-zuordnung-erwartet.json");
export const DEFAULT_EXPECTED_MAPPING = {
  source: "Besitzerliste 2026-12-29 (eingebaut)",
  expected: {
    11: "feat/red-morph-bottom-dock",
    12: "agent/redfit-01",
    13: "agent/redfit-04",
    14: "agent/redfit-05",
    15: "agent/redfit-03",
    17: null,
    18: "feat/red-id-home-web",
    20: null,
  },
  titles: {},
};
/** Remote branch prefixes searched by the title fallback (no gh). */
export const MAPPING_BRANCH_PREFIXES = ["agent/", "feat/", "integration/", "claude/"];
/**
 * Cone-mode sparse set for build worktrees. Root files (package.json,
 * package-lock.json, tsconfig*.json, vite.config.ts, eslint.config.js,
 * index.html, vitest.setup.ts) are always part of a cone; vendor/, sources/
 * and docs/ are not. public/ is needed by bundledWgerCatalog.test.ts, tools/
 * by verify-local.mjs.
 */
export const SPARSE_DIRS = ["src", "public", "tools"];
/** verify statuses that mean «nicht geprüft» (tooling/time), not a build verdict. */
export const UNCHECKED_STATUSES = new Set(["timeout", "install-failed", "worktree-failed", "checkout-failed", "no-report"]);

// ---------------------------------------------------------------- helpers

export function parseArgs(argv) {
  const opts = {
    fetch: true, build: true, buildBase: true, status: true, check: false,
    base: "origin/main", out: DEFAULT_OUT, maxBuild: 20, maxFiles: 80,
    only: null, buildTimeoutMin: 5,
  };
  const usage = () => new Error("Usage: node tools/pr-rohliste.mjs [--check] [--no-fetch] [--no-build] [--no-build-base] [--no-status] [--base <ref>] [--out <file>] [--max-build <n>] [--only <nr|branch>[,…]] [--build-timeout <min>]");
  // Returns the value after a flag; a missing value yields the usage error, not a TypeError.
  const value = (i) => {
    const v = argv[i + 1];
    if (v === undefined || v.startsWith("--")) throw usage();
    return v;
  };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    switch (arg) {
      case "--check": opts.check = true; break;
      case "--no-fetch": opts.fetch = false; break;
      case "--no-build": opts.build = false; break;
      case "--no-build-base": opts.buildBase = false; break;
      case "--no-status": opts.status = false; break;
      case "--base": opts.base = value(i); i += 1; break;
      case "--out": opts.out = resolve(root, value(i)); i += 1; break;
      case "--max-build": opts.maxBuild = Number(value(i)); i += 1; break;
      case "--only": opts.only = parseOnly(value(i)); i += 1; break;
      case "--build-timeout": opts.buildTimeoutMin = Number(value(i)); i += 1; break;
      default:
        throw new Error(`Unknown argument: ${arg}`);
    }
  }
  if (!opts.base || !opts.out || !Number.isFinite(opts.maxBuild)) throw usage();
  if (!Number.isFinite(opts.buildTimeoutMin) || opts.buildTimeoutMin <= 0) throw usage();
  if (opts.only && opts.only.length === 0) throw usage();
  return opts;
}

/** "18, #11,feat/x" → ["18", "11", "feat/x"]. Pure, tested. */
export function parseOnly(text) {
  return String(text ?? "")
    .split(",")
    .map((t) => t.trim().replace(/^#/, ""))
    .filter(Boolean);
}

/** True when the item is named in --only by PR number, branch or origin/branch. Pure, tested. */
export function matchesOnly(item, only) {
  if (!only || !only.length) return false;
  return only.some((t) => t === String(item.number) || t === item.branch || t === `origin/${item.branch}`);
}

/**
 * Decides whether one PR/branch gets a sparse build. Hard stops first (branch
 * missing, no own commits, conflict with main); then `--only` overrides the
 * «kein src/» and «in Sammel-PR enthalten» filters so a package.json-only PR
 * like #20 or a PR contained in #17 can still be built on request; last the
 * --max-build cap. Returns { build, reason?, selection? }. Pure, tested.
 */
export function shouldBuild(item, opts, builtSoFar = 0) {
  if (item.missing) return { build: false, reason: "Branch fehlt" };
  if (!item.commits?.length) return { build: false, reason: "keine eigenen Commits" };
  if (item.conflict !== false) {
    return {
      build: false,
      reason: item.conflict ? "Konflikt" : `Konflikt unbekannt: ${item.conflictNote || "ohne Grund"}`,
    };
  }
  if (opts.only) {
    if (!matchesOnly(item, opts.only)) return { build: false, reason: "nicht in --only" };
  } else {
    if (!item.classification?.src) return { build: false, reason: "kein src/" };
    if (item.containedIn?.length) return { build: false, reason: `in #${item.containedIn[0]} enthalten` };
  }
  if (builtSoFar >= (opts.maxBuild ?? Infinity)) return { build: false, reason: "max-build erreicht" };
  return { build: true, selection: opts.only ? "--only" : "auto" };
}

/** 42000 → "42 s", 192000 → "3,2 min". Pure, tested. */
export function formatDuration(ms) {
  if (!Number.isFinite(ms) || ms <= 0) return "0 s";
  if (ms < 60_000) return `${Math.round(ms / 1000)} s`;
  return `${(ms / 60_000).toFixed(1).replace(".", ",")} min`;
}

/**
 * True when `path` lies inside our own worktree directory. Case-insensitive on
 * Windows/macOS because `git worktree list` may report a different casing than
 * the one we created. Pure, tested in pr-rohliste.selftest.mjs.
 */
export function isOwnWorktreePath(path, dir = WORKTREE_DIR, platform = process.platform) {
  const fold = (p) => (platform === "win32" || platform === "darwin" ? p.toLowerCase() : p);
  const normalized = fold(resolve(path)).replace(/\\/g, "/");
  const base = fold(resolve(dir)).replace(/\\/g, "/").replace(/\/+$/, "");
  return normalized === base || normalized.startsWith(`${base}/`);
}

function run(cmd, args, options = {}) {
  const result = spawnSync(cmd, args, {
    cwd: options.cwd ?? root,
    encoding: "utf8",
    maxBuffer: 64 * 1024 * 1024,
    stdio: options.inherit ? "inherit" : "pipe",
    shell: false,
    // spawnSync kills the direct child (SIGTERM) after `timeout` ms. On Windows
    // grandchildren (npm.cmd → node) may survive; the caller notes that.
    ...(options.timeout ? { timeout: options.timeout } : {}),
  });
  return {
    ok: result.status === 0,
    status: result.status ?? -1,
    stdout: (result.stdout ?? "").toString(),
    stderr: (result.stderr ?? "").toString(),
    error: result.error,
    signal: result.signal ?? null,
    timedOut: result.error?.code === "ETIMEDOUT",
  };
}

const git = (args, options) => run("git", args, options);

function lines(text) {
  return text.split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
}

/** "git version 2.47.1.windows.1" → true when merge-tree --write-tree exists (≥ 2.38). Pure, tested. */
export function gitSupportsWriteTree(versionText) {
  const m = (versionText ?? "").match(/(\d+)\.(\d+)/);
  if (!m) return false;
  const [major, minor] = [Number(m[1]), Number(m[2])];
  return major > 2 || (major === 2 && minor >= 38);
}

/** Path classification for one PR/branch. Pure, tested in pr-rohliste.selftest.mjs. */
export function classifyFiles(files) {
  const has = (fn) => files.some(fn);
  return {
    src: has((f) => f.startsWith("src/")),
    storage: has((f) => f.startsWith("src/services/storage/") || /migrat/i.test(f)),
    vendor: has((f) => f.startsWith("vendor/")),
    packageFiles: has((f) => /^package(-lock)?\.json$/.test(f)),
    gitattributes: has((f) => f === ".gitattributes" || f.endsWith("/.gitattributes")),
    workflows: has((f) => f.startsWith(".github/")),
    docsOnly: files.length > 0 && files.every((f) =>
      /\.(md|txt)$/i.test(f) || f.startsWith("docs/") || f.startsWith("obsidian/")),
  };
}

/** "3 files changed, 10 insertions(+), 2 deletions(-)" → {files, insertions, deletions} */
export function parseShortstat(text) {
  const n = (re) => Number((text.match(re) ?? [0, 0])[1]);
  return {
    files: n(/(\d+) files? changed/),
    insertions: n(/(\d+) insertions?\(\+\)/),
    deletions: n(/(\d+) deletions?\(-\)/),
  };
}

/**
 * Splits `git diff --stat` output (per Auftrag) into the per-file stat lines and
 * the summary. The summary is the last non-empty line ("N files changed, …");
 * everything before it is one line per file ("path | 12 +++---"). Binary files
 * show "Bin" instead of a count and are kept as-is. Pure, tested.
 */
export function parseDiffStat(text) {
  const all = lines(text);
  if (all.length === 0) return { statLines: [], shortstat: parseShortstat("") };
  const last = all.at(-1);
  if (/\d+ files? changed/.test(last)) {
    return { statLines: all.slice(0, -1), shortstat: parseShortstat(last) };
  }
  return { statLines: all, shortstat: parseShortstat("") };
}

/** Conflicted paths from `git merge-tree --write-tree --name-only` output (exit 1). */
export function parseMergeTreeConflicts(stdout) {
  // Format: <tree OID>\n<conflicted path>\n...\n\n<informational messages>
  const raw = stdout.split(/\r?\n/);
  const paths = [];
  for (const line of raw.slice(1)) {
    if (line.trim() === "") break;
    paths.push(line.trim());
  }
  return paths.filter((l) => !/^[0-9a-f]{40,64}$/.test(l));
}

/**
 * Interprets a `git merge-tree --write-tree --name-only` result.
 * Exit 0 = clean, 1 = content conflicts, anything else = git could not merge at all
 * (missing objects, old git, bad ref). The reason is kept so the table never says
 * "unbekannt" silently. Pure, tested in pr-rohliste.selftest.mjs.
 */
export function interpretMergeTree(result) {
  if (!result) return { conflict: null, conflictFiles: [], note: "merge-tree nicht ausgeführt" };
  if (result.error) {
    return { conflict: null, conflictFiles: [], note: `merge-tree nicht startbar: ${result.error.message ?? String(result.error)}` };
  }
  if (result.status === 0) return { conflict: false, conflictFiles: [], note: "" };
  if (result.status === 1) {
    return { conflict: true, conflictFiles: parseMergeTreeConflicts(result.stdout ?? ""), note: "" };
  }
  const detail = ((result.stderr ?? "").trim() || (result.stdout ?? "").trim()).split(/\r?\n/)[0] ?? "";
  return {
    conflict: null,
    conflictFiles: [],
    note: `merge-tree exit ${result.status}${detail ? `: ${detail}` : ""}`,
  };
}

/**
 * Fallback when `git merge-tree --write-tree` is missing (git < 2.38): files the
 * PR changed that main also changed since the merge-base. Not a real conflict
 * check, only "möglicher Konflikt". Pure, tested in pr-rohliste.selftest.mjs.
 */
export function overlappingFiles(prFiles, baseFiles) {
  const set = new Set(baseFiles);
  return prFiles.filter((f) => set.has(f));
}

/**
 * Text for the "Prüflauf" column. Order: own verify run → measurement from
 * KNOWN_BUILDS_FILE (with its source) → «nicht geprüft (<Grund>)». Every skip
 * reason, including --no-build, is wrapped the same way. Pure, tested.
 */
export function buildColumn(item, known = null) {
  if (item.verify) return verifySummary(item.verify);
  const measured = known?.builds?.[item.branch];
  if (measured) return `${measured} (${known.source ?? "Messung"})`;
  if (item.buildSkipReason) return `nicht geprüft (${item.buildSkipReason})`;
  return "–";
}

/**
 * One-line result of a verify run. Timeout and failed npm ci are «nicht
 * geprüft», never «Fehler» or ✗: the stages did not get a fair run. Tool
 * errors (worktree/checkout/no report) stay visible as «Fehler: …». A real run
 * shows stages, duration, install mode and, for --only builds, the reminder
 * that the branch head was built rather than a file subset. Pure, tested.
 */
export function verifySummary(v) {
  if (!v) return "nicht gebaut";
  if (v.status === "timeout") {
    const after = v.durationMs ? `, abgebrochen nach ${formatDuration(v.durationMs)}` : "";
    return `nicht geprüft (Zeitlimit ${v.timeoutMin ?? "?"} min${after})`;
  }
  if (v.status === "install-failed") return "nicht geprüft (npm ci fehlgeschlagen)";
  if (v.status === "worktree-failed" || v.status === "checkout-failed" || v.status === "no-report") {
    return `Fehler: ${v.status}`;
  }
  const parts = [stageSummary(v)];
  if (v.durationMs) parts.push(formatDuration(v.durationMs));
  if (v.install) parts.push(v.install);
  if (v.selection === "--only") parts.push("Branch-Head gebaut, nicht nur Teil-Dateien");
  return parts.join(" · ");
}

/** Text for the "Konflikt mit main" column. Pure, tested. */
export function conflictColumn(item) {
  if (item.missing) return "Branch fehlt";
  if (item.conflictMode === "fallback") {
    return item.conflictFiles.length
      ? `möglicher Konflikt (${item.conflictFiles.length} gemeinsame Dateien, Fallback)`
      : "keiner erkennbar (Fallback merge-base, kein merge-tree)";
  }
  if (item.conflict === null) return `unbekannt (${item.conflictNote || "ohne Grund"})`;
  return item.conflict ? `JA (${item.conflictFiles.length})` : "nein";
}

export function ageInDays(isoDate, now = new Date()) {
  if (!isoDate) return null;
  const then = new Date(isoDate);
  if (Number.isNaN(then.getTime())) return null;
  return Math.max(0, Math.round((now.getTime() - then.getTime()) / 86_400_000));
}

const yesNo = (v) => (v === null || v === undefined ? "?" : v ? "ja" : "nein");

// ---------------------------------------------------------------- PR → branch mapping (pure)

const stripOrigin = (b) => String(b ?? "").trim().replace(/^origin\//, "");

/**
 * True when `actual` is the expected branch or extends it at a word boundary:
 * "agent/redfit-01" matches "agent/redfit-01-opengym-training", but not
 * "agent/redfit-010". Pure, tested.
 */
export function branchMatchesExpected(actual, expected) {
  const a = stripOrigin(actual);
  const e = stripOrigin(expected);
  if (!a || !e) return false;
  if (a === e) return true;
  return a.startsWith(e) && /[-/_.]/.test(a.charAt(e.length));
}

/**
 * Compares the real head branch of each PR with the owner's expected mapping.
 * `items`: [{ number, branch | null, branchSource?, branchNote? }]. `expected`:
 * { "<nr>": "<branch prefix>" | null }. One row per expected PR number, sorted:
 *   bestätigt · korrigiert (erwartet X, ist Y) · ergänzt (vorher unbekannt) ·
 *   nicht bestimmbar (+ note, with prefix candidates from `remoteBranches` if given).
 * No git call. Pure, tested.
 */
export function compareMapping(items, expected, { remoteBranches = [] } = {}) {
  const numbers = Object.keys(expected ?? {}).sort((x, y) => Number(x) - Number(y));
  return numbers.map((nr) => {
    const exp = expected[nr] ?? null;
    const item = items.find((it) => String(it.number) === String(nr));
    const actual = item?.branch ? stripOrigin(item.branch) : null;
    const row = { number: Number(nr), expected: exp, actual, source: item?.branchSource ?? null, result: "", note: item?.branchNote ?? "" };
    if (!actual) {
      row.result = "nicht bestimmbar";
      if (!row.note) row.note = item ? "kein Branch ermittelt" : "PR nicht in der Liste";
      const candidates = exp ? remoteBranches.map(stripOrigin).filter((b) => branchMatchesExpected(b, exp)) : [];
      if (candidates.length) row.note += `; Kandidaten nach Präfix: ${candidates.join(", ")}`;
      return row;
    }
    if (exp === null) row.result = "ergänzt (vorher unbekannt)";
    else if (branchMatchesExpected(actual, exp)) row.result = "bestätigt";
    else row.result = `korrigiert (erwartet ${exp}, ist ${actual})`;
    return row;
  });
}

/**
 * Fallback without gh: finds the branch whose last commits carry exactly the PR
 * title. `branchLogs`: { "<branch>": ["<subject>", …] }. Exactly one branch →
 * { branch, reason: "" }; several → ambiguous, none → no hit; both return null.
 * Pure, tested.
 */
export function guessBranchByTitle(prTitle, branchLogs) {
  const title = String(prTitle ?? "").trim();
  if (!title) return { branch: null, reason: "kein PR-Titel" };
  const hits = Object.entries(branchLogs ?? {})
    .filter(([, subjects]) => (subjects ?? []).some((s) => String(s).trim() === title))
    .map(([branch]) => stripOrigin(branch));
  if (hits.length === 1) return { branch: hits[0], reason: "" };
  if (hits.length > 1) return { branch: null, reason: `mehrdeutig: ${hits.join(", ")}` };
  return { branch: null, reason: "kein Commit-Titel gleich dem PR-Titel" };
}

/** "5 bestätigt, 1 korrigiert (#11), 2 ergänzt, 0 nicht bestimmbar". Pure, tested. */
export function summarizeMapping(rows) {
  const by = (re) => rows.filter((r) => re.test(r.result));
  const corrected = by(/^korrigiert/);
  const undecided = by(/^nicht bestimmbar/);
  const tag = (list) => (list.length ? ` (${list.map((r) => `#${r.number}`).join(", ")})` : "");
  return `${by(/^bestätigt/).length} bestätigt, ${corrected.length} korrigiert${tag(corrected)}, ${by(/^ergänzt/).length} ergänzt, ${undecided.length} nicht bestimmbar${tag(undecided)}`;
}

// ---------------------------------------------------------------- steps

/** Loads the expected mapping file or falls back to the built-in owner's list. */
function loadExpectedMapping(log) {
  if (existsSync(EXPECTED_MAPPING_FILE)) {
    try {
      const parsed = JSON.parse(readFileSync(EXPECTED_MAPPING_FILE, "utf8"));
      if (parsed && parsed.expected && typeof parsed.expected === "object") {
        log.push(`Erwartete Zuordnung geladen: ${Object.keys(parsed.expected).length} PRs aus ${EXPECTED_MAPPING_FILE} (${parsed.source ?? "ohne Quelle"})`);
        return { source: parsed.source ?? "ohne Quelle", expected: parsed.expected, titles: parsed.titles ?? {} };
      }
      log.push("pr-zuordnung-erwartet.json ohne Feld «expected», eingebaute Besitzerliste verwendet");
    } catch (error) {
      log.push(`pr-zuordnung-erwartet.json nicht lesbar (${error instanceof Error ? error.message : String(error)}), eingebaute Besitzerliste verwendet`);
    }
  } else {
    log.push(`Erwartete Zuordnung: eingebaute ${DEFAULT_EXPECTED_MAPPING.source}, Datei ${EXPECTED_MAPPING_FILE} fehlt`);
  }
  return DEFAULT_EXPECTED_MAPPING;
}

/** `git log origin/<branch> --format=%s -5` for every agent/feat/integration/claude branch. */
function collectBranchLogs(branches) {
  const logs = {};
  for (const branch of branches) {
    const short = stripOrigin(branch);
    if (!MAPPING_BRANCH_PREFIXES.some((p) => short.startsWith(p))) continue;
    const result = git(["log", `origin/${short}`, "--format=%s", "-5"]);
    logs[short] = result.ok ? lines(result.stdout) : [];
  }
  return logs;
}

/**
 * Builds the mapping rows for the current run. PR mode: headRefName from gh.
 * Branch mode: title fallback via commit subjects (needs `titles` in the expected
 * file), else «nicht bestimmbar» with prefix candidates among the remote branches.
 */
function buildMapping(mode, items, expectedMapping, log) {
  let rows;
  if (mode === "pr") {
    rows = compareMapping(
      items.map((it) => ({ number: it.number, branch: it.branch, branchSource: "gh pr list (headRefName)" })),
      expectedMapping.expected,
    );
  } else {
    const remoteBranches = items.map((it) => it.branch);
    const branchLogs = collectBranchLogs(remoteBranches);
    log.push(`Fallback Zuordnung ohne gh: Commit-Titel von ${Object.keys(branchLogs).length} Branches (${MAPPING_BRANCH_PREFIXES.join(", ")}) gelesen`);
    const guessed = Object.keys(expectedMapping.expected).map((nr) => {
      const title = expectedMapping.titles?.[nr];
      if (!title) return { number: Number(nr), branch: null, branchNote: "ohne gh und ohne PR-Titel in pr-zuordnung-erwartet.json nicht bestimmbar" };
      const g = guessBranchByTitle(title, branchLogs);
      return { number: Number(nr), branch: g.branch, branchSource: "Commit-Titel (git log -5)", branchNote: g.reason };
    });
    rows = compareMapping(guessed, expectedMapping.expected, { remoteBranches });
  }
  log.push(`Zuordnung PR → Branch (${expectedMapping.source}): ${summarizeMapping(rows)}`);
  return { source: expectedMapping.source, mode, rows };
}

function listLeftoverWorktrees(log) {
  const result = git(["worktree", "list", "--porcelain"]);
  const paths = lines(result.stdout)
    .filter((l) => l.startsWith("worktree "))
    .map((l) => l.slice("worktree ".length));
  log.push(`git worktree list: ${paths.length} Worktrees — ${paths.join(" · ") || "keine"}`);
  for (const p of paths) {
    const normalized = resolve(p);
    if (isOwnWorktreePath(normalized)) {
      log.push(`Rest aus früherem Lauf entfernt: ${normalized}`);
      git(["worktree", "remove", "--force", normalized]);
    } else if (!existsSync(normalized)) {
      // Folder is gone but git still lists it: prune below removes only the entry.
      log.push(`Worktree-Eintrag ohne Ordner (wird durch prune entfernt): ${normalized}`);
    }
  }
  const prune = git(["worktree", "prune", "--verbose"]);
  const pruned = lines(`${prune.stdout}\n${prune.stderr}`);
  log.push(`git worktree prune: ${prune.ok ? (pruned.length ? pruned.join(" · ") : "nichts zu entfernen") : `FEHLER (exit ${prune.status})`}`);
  // Fremde Worktrees (z. B. Red-Fit-fuenfzig für #20) werden nie angefasst.
  return paths;
}

function fetchAll(log) {
  const result = git(["fetch", "--all", "--prune"]);
  log.push(`git fetch --all --prune: ${result.ok ? "ok" : `FEHLER (exit ${result.status}) ${result.stderr.trim()}`}`);
  return result.ok;
}

function ghAvailable(log) {
  const auth = run("gh", ["auth", "status"]);
  if (auth.error) {
    log.push("gh: nicht installiert → Branch-Liste statt PR-Liste");
    return false;
  }
  if (!auth.ok) {
    log.push(`gh: nicht angemeldet (exit ${auth.status}) → Branch-Liste statt PR-Liste`);
    return false;
  }
  log.push("gh: angemeldet");
  return true;
}

function listPullRequests(log) {
  const fields = "number,headRefName,baseRefName,title,createdAt,updatedAt,url,isDraft,author";
  const list = run("gh", ["pr", "list", "--state", "open", "--limit", "200", "--json", fields]);
  if (!list.ok) {
    log.push(`gh pr list fehlgeschlagen: ${list.stderr.trim()}`);
    return null;
  }
  const prs = JSON.parse(list.stdout || "[]");
  return prs.map((pr) => {
    const view = run("gh", ["pr", "view", String(pr.number), "--json",
      "mergeable,mergeStateStatus,additions,deletions,changedFiles,headRefOid"]);
    const extra = view.ok ? JSON.parse(view.stdout || "{}") : {};
    return {
      number: pr.number,
      branch: pr.headRefName,
      baseRef: pr.baseRefName,
      title: pr.title,
      createdAt: pr.createdAt,
      updatedAt: pr.updatedAt,
      url: pr.url,
      isDraft: Boolean(pr.isDraft),
      author: pr.author?.login ?? "",
      githubMergeable: extra.mergeable ?? "UNKNOWN",
      githubMergeState: extra.mergeStateStatus ?? "UNKNOWN",
    };
  });
}

function listRemoteBranches(base) {
  const result = git(["for-each-ref", "--format=%(refname:short)|%(creatordate:iso-strict)",
    "refs/remotes/origin"]);
  const baseShort = base.replace(/^refs\/remotes\//, "");
  return lines(result.stdout)
    .map((l) => l.split("|"))
    .filter(([name]) => name !== "origin/HEAD" && name !== baseShort)
    .map(([name, date], index) => ({
      number: index + 1,
      branch: name.replace(/^origin\//, ""),
      baseRef: "main",
      title: `(Branch) ${name.replace(/^origin\//, "")}`,
      createdAt: date,
      updatedAt: date,
      url: "",
      isDraft: false,
      author: "",
      githubMergeable: "n/a",
      githubMergeState: "n/a",
    }));
}

function analyseItem(item, base, opts, gitSupportsMergeTree, log) {
  const ref = `origin/${item.branch}`;
  const exists = git(["rev-parse", "--verify", "--quiet", `${ref}^{commit}`]);
  if (!exists.ok) {
    return { ...item, ref, missing: true, commits: [], files: [], classification: classifyFiles([]),
      conflict: null, conflictFiles: [], conflictNote: "Branch fehlt", shortstat: parseShortstat("") };
  }
  const head = exists.stdout.trim();
  // Named logResult on purpose: `log` is the protocol array passed in as parameter.
  const logResult = git(["log", "--reverse", "--format=%H|%aI|%s", `${base}..${ref}`]);
  const commits = lines(logResult.stdout).map((l) => {
    const [sha, date, ...subject] = l.split("|");
    return { sha, date, subject: subject.join("|") };
  });
  // File list from --name-only (full paths, never abbreviated); stat lines per
  // file and the summary from one `git diff --stat` call, as the Auftrag asks.
  // --stat=<width>,<name-width> keeps long vendor/ paths readable instead of "…/x.js".
  const files = lines(git(["diff", "--name-only", `${base}...${ref}`]).stdout);
  const { statLines, shortstat } = parseDiffStat(
    git(["diff", "--stat=400,300", `${base}...${ref}`]).stdout);

  let merge = { conflict: null, conflictFiles: [], note: "git < 2.38, merge-tree --write-tree fehlt" };
  let conflictMode = "merge-tree";
  if (gitSupportsMergeTree) {
    merge = interpretMergeTree(git(["merge-tree", "--write-tree", "--name-only", base, ref]));
  } else {
    // Fallback per Auftrag: merge-base + überschneidende Dateinamen = «möglicher Konflikt».
    conflictMode = "fallback";
    const mergeBase = lines(git(["merge-base", base, ref]).stdout)[0];
    if (mergeBase) {
      const baseFiles = lines(git(["diff", "--name-only", `${mergeBase}..${base}`]).stdout);
      const overlap = overlappingFiles(files, baseFiles);
      merge = {
        conflict: null,
        conflictFiles: overlap,
        note: overlap.length
          ? `möglicher Konflikt: ${overlap.length} Dateien auch auf main geändert (Fallback merge-base ${mergeBase.slice(0, 8)}, merge-tree fehlt)`
          : `kein gemeinsamer Dateipfad mit main seit merge-base ${mergeBase.slice(0, 8)} (Fallback, merge-tree fehlt)`,
      };
    } else {
      merge.note = "merge-base nicht bestimmbar, merge-tree fehlt";
    }
  }
  if (merge.conflict === null) log.push(`Konflikt für ${ref} nicht sicher: ${merge.note}`);
  const { conflict, conflictFiles, note: conflictNote } = merge;
  const firstCommitDate = commits[0]?.date ?? item.createdAt;
  return {
    ...item,
    ref,
    head,
    missing: false,
    commits,
    files,
    statLines,
    shortstat,
    classification: classifyFiles(files),
    conflict,
    conflictMode,
    conflictFiles,
    conflictNote,
    firstCommitDate,
    ageDays: ageInDays(firstCommitDate),
    lastCommitDate: commits.at(-1)?.date ?? null,
    behindBase: Number(lines(git(["rev-list", "--count", `${ref}..${base}`]).stdout)[0] ?? 0),
  };
}

/** Marks items whose commits are all contained in another open item (collector PR). */
function markContained(items) {
  for (const a of items) {
    a.containedIn = [];
    if (a.missing || a.commits.length === 0) continue;
    for (const b of items) {
      if (a === b || b.missing || b.commits.length === 0) continue;
      const ancestor = git(["merge-base", "--is-ancestor", a.ref, b.ref]);
      if (ancestor.ok && a.head !== b.head) a.containedIn.push(b.number);
    }
  }
}

function linkNodeModules(worktreePath) {
  const source = join(root, "node_modules");
  const target = join(worktreePath, "node_modules");
  if (!existsSync(source) || existsSync(target)) return false;
  try {
    symlinkSync(source, target, process.platform === "win32" ? "junction" : "dir");
    return true;
  } catch {
    return false;
  }
}

/**
 * Removes the node_modules link we created, never a real directory. A junction is
 * recognised either via lstat or, as a second check, via readlink: if the target
 * resolves to the root node_modules it is our link. A real directory (npm ci ran
 * in the worktree) is left alone; git worktree remove deletes it with the worktree.
 */
function unlinkNodeModules(worktreePath) {
  const target = join(worktreePath, "node_modules");
  const source = resolve(join(root, "node_modules"));
  let isLink = false;
  try {
    isLink = lstatSync(target).isSymbolicLink();
  } catch { return; /* not present */ }
  if (!isLink) {
    try {
      isLink = resolve(readlinkSync(target)) === source;
    } catch { /* a real directory: readlink fails */ }
  }
  if (!isLink) return;
  try {
    // rmdirSync on a junction/symlinked dir removes only the link itself on Windows.
    if (process.platform === "win32") rmdirSync(target); else unlinkSync(target);
  } catch { /* already gone */ }
}

/**
 * Sparse cone worktree (src, public, tools + root files; never vendor/) and
 * verify-local.mjs under a time limit. Sequence per Auftrag:
 *   git worktree add --no-checkout <path> <ref>
 *   git sparse-checkout init --cone · git sparse-checkout set src public tools
 *   git checkout
 * Returns stage results; status «timeout» / «install-failed» mean «nicht
 * geprüft». The worktree is always removed in `finally`.
 */
function verifyRef(label, ref, needsInstall, log, opts = {}, selection = "auto") {
  mkdirSync(WORKTREE_DIR, { recursive: true });
  const path = join(WORKTREE_DIR, label.replace(/[^a-zA-Z0-9._-]/g, "_"));
  const timeoutMin = opts.buildTimeoutMin ?? 5;
  const result = {
    label, ref, worktree: path, stages: {}, status: "not-run", note: "",
    selection, timeoutMin, durationMs: 0, sparse: SPARSE_DIRS.join(" "),
  };
  const add = git(["worktree", "add", "--no-checkout", "--detach", path, ref]);
  if (!add.ok) {
    result.status = "worktree-failed";
    result.note = add.stderr.trim();
    log.push(`Worktree für ${label} fehlgeschlagen: ${result.note}`);
    return result;
  }
  try {
    const init = git(["sparse-checkout", "init", "--cone"], { cwd: path });
    if (!init.ok) result.note += `sparse-checkout init: ${init.stderr.trim()}; `;
    // --cone also on `set`: newer git deprecates `init`, so this line alone suffices there.
    const set = git(["sparse-checkout", "set", "--cone", ...SPARSE_DIRS], { cwd: path });
    if (!set.ok) {
      result.status = "checkout-failed";
      result.note += `sparse-checkout set: ${set.stderr.trim()}`;
      return result;
    }
    // Populates the sparse working tree from the already set HEAD (detached).
    const checkout = git(["checkout", "--quiet", "--detach", ref], { cwd: path });
    if (!checkout.ok) {
      result.status = "checkout-failed";
      result.note += `checkout: ${checkout.stderr.trim()}`;
      return result;
    }
    if (!existsSync(join(path, "package.json"))) {
      // HEAD was already at <ref>, so some git versions treat the checkout as a
      // no-op on an empty index. Populate the sparse tree explicitly instead.
      const populate = git(["read-tree", "-mu", "HEAD"], { cwd: path });
      result.note += `checkout füllte den Baum nicht, read-tree -mu HEAD ${populate.ok ? "nachgeholt" : `fehlgeschlagen: ${populate.stderr.trim()}`}; `;
      if (!populate.ok || !existsSync(join(path, "package.json"))) {
        result.status = "checkout-failed";
        result.note += "kein package.json im Worktree (Cone leer?)";
        return result;
      }
    }
    const vendorPresent = existsSync(join(path, "vendor"));
    log.push(`Sparse-Checkout ${label}: Cone ${SPARSE_DIRS.join(", ")} + Root-Dateien${vendorPresent ? " — ACHTUNG: vendor/ trotzdem vorhanden" : ", ohne vendor/"}`);
    if (vendorPresent) result.note += "vendor/ trotz Cone vorhanden; ";

    // Older branches may predate tools/verify-local.mjs; use the root copy inside
    // the disposable worktree so its `root` resolves to the worktree, not to main.
    const verifyScript = join(path, "tools", "verify-local.mjs");
    if (!existsSync(verifyScript)) {
      mkdirSync(dirname(verifyScript), { recursive: true });
      copyFileSync(join(root, "tools", "verify-local.mjs"), verifyScript);
      result.note += "verify-local.mjs aus Root kopiert (fehlt im Branch); ";
      log.push(`Prüflauf ${label}: tools/verify-local.mjs fehlt im Branch, Root-Kopie verwendet`);
    }

    const linked = !needsInstall && linkNodeModules(path);
    const flags = linked ? ["--skip-install"] : [];
    result.install = linked ? "root node_modules verlinkt" : "npm ci";
    log.push(`Prüflauf ${label} (${ref}): ${result.install}, Zeitlimit ${timeoutMin} min`);
    const started = Date.now();
    const verify = run(process.execPath, [verifyScript, ...flags],
      { cwd: path, inherit: true, timeout: timeoutMin * 60_000 });
    result.durationMs = Date.now() - started;
    if (verify.timedOut) {
      result.status = "timeout";
      result.note += `Zeitlimit ${timeoutMin} min erreicht nach ${formatDuration(result.durationMs)}; auf Windows laufen npm-Kindprozesse evtl. weiter (Task-Manager prüfen)`;
      log.push(`Prüflauf ${label}: ${result.note}`);
      return result;
    }
    const reportPath = join(path, "artifacts", "verify-local.json");
    if (existsSync(reportPath)) {
      const report = JSON.parse(readFileSync(reportPath, "utf8"));
      for (const stage of report.stages) result.stages[stage.name] = stage.status;
      result.status = result.stages.install === "failed" ? "install-failed" : report.status;
      result.node = report.node;
      log.push(`Prüflauf ${label}: ${result.status} nach ${formatDuration(result.durationMs)}`);
    } else {
      result.status = "no-report";
      result.note += `verify-local exit ${verify.status}`;
    }
  } finally {
    unlinkNodeModules(path);
    const removed = git(["worktree", "remove", "--force", path]);
    if (!removed.ok) log.push(`Worktree ${path} konnte nicht entfernt werden: ${removed.stderr.trim()}`);
    else log.push(`Worktree ${label} entfernt`);
  }
  return result;
}

// ---------------------------------------------------------------- output

function stageSummary(v) {
  if (!v) return "nicht gebaut";
  if (v.status === "worktree-failed" || v.status === "checkout-failed" || v.status === "no-report") {
    return `Fehler: ${v.status}`;
  }
  const order = ["typecheck", "lint", "tests", "build"];
  return order.map((s) => `${s} ${v.stages[s] === "passed" ? "✓" : v.stages[s] === "failed" ? "✗" : "–"}`).join(", ");
}

export function renderMarkdown(data) {
  const { mode, base, baseHead, generatedAt, items, baseVerify, log, opts, knownBuilds = null } = data;
  const out = [];
  out.push(`# PR-Rohliste RED Fit — ${generatedAt.slice(0, 10)}`);
  out.push("");
  out.push(mode === "pr"
    ? "Quelle: **GitHub-PR-Liste** (`gh pr list --state open`, je PR `gh pr view`)."
    : "Quelle: **Branch-Liste statt PR-Liste** (gh fehlt oder nicht angemeldet; `refs/remotes/origin/*` gegen main verglichen). Die Nummer ist nur eine Laufnummer, keine PR-Nummer.");
  out.push("");
  out.push(`Basis: \`${base}\` @ \`${baseHead}\` · Node ${process.version} · ${process.platform}`);
  out.push("Regeln: nichts gemergt, geschlossen, kommentiert, gepusht oder gelöscht. Nur lesen, lokal prüfen.");
  out.push("");
  out.push("## Basis (Root-PWA auf main)");
  out.push("");
  out.push(baseVerify
    ? `- Prüflauf auf \`${base}\`: **${baseVerify.status}** — ${verifySummary(baseVerify)}${baseVerify.note ? ` · ${baseVerify.note}` : ""}`
    : "- Prüflauf auf der Basis nicht ausgeführt (--no-build-base).");
  out.push("");
  out.push("## Übersicht");
  out.push("");
  out.push("| Nr | Branch | Titel | Alter (Tage) | Commits | Konflikt mit main | Dateien (+/−) | src/ | storage/Migration | vendor/ | package* | .gitattributes | enthalten in | Prüflauf |");
  out.push("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|");
  for (const it of items) {
    const c = it.classification;
    out.push(`| ${it.number} | \`${it.branch}\` | ${it.title.replace(/\|/g, "\\|")}${it.isDraft ? " (Draft)" : ""} | ${it.ageDays ?? "?"} | ${it.commits.length} | ${conflictColumn(it)} | ${it.shortstat.files} (+${it.shortstat.insertions}/−${it.shortstat.deletions}) | ${yesNo(c.src)} | ${yesNo(c.storage)} | ${yesNo(c.vendor)} | ${yesNo(c.packageFiles)} | ${yesNo(c.gitattributes)} | ${it.containedIn?.length ? it.containedIn.map((n) => `#${n}`).join(", ") : "–"} | ${buildColumn(it, knownBuilds)} |`);
  }
  out.push("");
  out.push("Legende: Alter = Tage seit dem ersten eigenen Commit. «enthalten in» = alle Commits dieser PR stecken schon in der genannten PR (Sammel-PR, nur diese bauen). storage/Migration = `src/services/storage/` oder Dateiname mit «migrat». «möglicher Konflikt» = Fallback ohne merge-tree, nur gleiche Dateipfade, kein echter Merge-Test. Prüflauf «(Messung …)» = fremder Messwert aus `.red-loop-anhang/pr-build-messung.json`, in diesem Lauf nicht neu gebaut. Prüflauf läuft im Sparse-Cone-Worktree (`src`, `public`, `tools` + Root-Dateien, ohne `vendor/`) mit Zeitlimit; «nicht geprüft (Zeitlimit …)» und «nicht geprüft (npm ci fehlgeschlagen)» sind kein Urteil über den Code. Gebaut wird immer der Branch-Head, nie nur die Teil-Dateien einer gemischten PR.");
  out.push("");
  out.push(...renderMappingSection(data.mapping));
  out.push("## Details je PR/Branch");
  for (const it of items) {
    out.push("");
    out.push(`### #${it.number} — ${it.title}`);
    out.push("");
    out.push(`- Branch: \`${it.branch}\`${it.url ? ` · ${it.url}` : ""}${it.author ? ` · von ${it.author}` : ""}`);
    if (it.missing) { out.push("- **Remote-Branch nicht gefunden** (nach fetch --prune)."); continue; }
    out.push(`- Erster Commit: ${it.firstCommitDate ?? "?"} · letzter: ${it.lastCommitDate ?? "?"} · ${it.behindBase} Commits hinter main`);
    if (mode === "pr") out.push(`- GitHub: mergeable=${it.githubMergeable}, state=${it.githubMergeState}`);
    out.push(it.conflictMode === "fallback"
      ? `- Konflikt (Fallback merge-base, kein merge-tree): ${conflictColumn(it)} — ${it.conflictNote}`
      : `- Konflikt (merge-tree): ${it.conflict === null ? `unbekannt — ${it.conflictNote || "ohne Grund"}` : it.conflict ? "JA" : "nein"}`);
    if (it.conflictFiles.length) out.push(`  - ${it.conflictMode === "fallback" ? "Gemeinsam geänderte Dateien" : "Konfliktdateien"}: ${it.conflictFiles.map((f) => `\`${f}\``).join(", ")}`);
    if (it.classification.docsOnly) out.push("- Nur Doku/Markdown.");
    out.push(`- Commits (${it.commits.length}):`);
    for (const cm of it.commits.slice(0, 15)) out.push(`  - \`${cm.sha.slice(0, 8)}\` ${cm.date.slice(0, 10)} ${cm.subject}`);
    if (it.commits.length > 15) out.push(`  - … ${it.commits.length - 15} weitere`);
    out.push(`- Dateien (${it.files.length}):`);
    for (const f of it.files.slice(0, opts.maxFiles)) out.push(`  - \`${f}\``);
    if (it.files.length > opts.maxFiles) out.push(`  - … ${it.files.length - opts.maxFiles} weitere`);
    if (it.statLines?.length) {
      out.push(`- \`git diff --stat ${base}...${it.ref}\` (${it.shortstat.files} Dateien, +${it.shortstat.insertions}/−${it.shortstat.deletions}):`);
      out.push("");
      out.push("  ```");
      for (const s of it.statLines.slice(0, opts.maxFiles)) out.push(`  ${s}`);
      if (it.statLines.length > opts.maxFiles) out.push(`  … ${it.statLines.length - opts.maxFiles} weitere Zeilen`);
      out.push("  ```");
    }
    if (it.verify) {
      out.push(`- Prüflauf: **${it.verify.status}** — ${verifySummary(it.verify)}${it.verify.note ? ` · ${it.verify.note}` : ""}`);
      if (it.verify.selection === "--only") out.push("  - Hinweis: über `--only` angefordert; geprüft wurde der komplette Branch-Head, nicht nur die in der Bewertung ausgewählten Dateien.");
    } else if (knownBuilds?.builds?.[it.branch]) {
      out.push(`- Prüflauf: in diesem Lauf nicht ausgeführt (${it.buildSkipReason ?? "–"}); Messwert: ${buildColumn(it, knownBuilds)}`);
    } else if (it.buildSkipReason) {
      out.push(`- Prüflauf: nicht ausgeführt (${it.buildSkipReason})`);
    }
  }
  out.push("");
  out.push("## Protokoll");
  out.push("");
  for (const l of log) out.push(`- ${l}`);
  out.push("");
  return out.join("\n");
}

/**
 * Section «Zuordnung PR → Branch». Empty array when no mapping was built, so the
 * markdown of older runs stays identical. Pure, tested.
 */
export function renderMappingSection(mapping) {
  if (!mapping?.rows?.length) return [];
  const cell = (v) => String(v ?? "–").replace(/\|/g, "\\|");
  const out = [];
  out.push("## Zuordnung PR → Branch");
  out.push("");
  out.push(`Erwartet laut ${mapping.source}; ermittelt ${mapping.mode === "pr"
    ? "über `gh pr list --json headRefName` (je PR der echte Head-Branch)."
    : "ohne gh über Commit-Titel (`git log origin/<branch> --format=%s -5`, Treffer nur bei identischem Titel) — nur so weit PR-Titel in `pr-zuordnung-erwartet.json` stehen."}`);
  out.push("");
  out.push("| Nr | erwartet | ermittelt | Quelle | Ergebnis |");
  out.push("|---|---|---|---|---|");
  for (const r of mapping.rows) {
    const result = r.note && /^nicht bestimmbar/.test(r.result) ? `${r.result} — ${r.note}` : r.result;
    out.push(`| #${r.number} | ${r.expected ? `\`${cell(r.expected)}\`` : "unbekannt"} | ${r.actual ? `\`${cell(r.actual)}\`` : "–"} | ${cell(r.source)} | ${cell(result)} |`);
  }
  out.push("");
  out.push(`Summe: ${summarizeMapping(mapping.rows)}. «bestätigt» = Präfix passt (z. B. \`agent/redfit-01\` auf \`agent/redfit-01-opengym-training\`); «korrigiert» = anderer Branch als erwartet; «ergänzt» = vorher unbekannt; «nicht bestimmbar» = kein Branch ermittelbar, nichts behauptet.`);
  out.push("");
  return out;
}

export function renderStatusBlock(data) {
  const { mode, base, baseHead, generatedAt, items, baseVerify, opts } = data;
  const built = items.filter((i) => i.verify);
  const checked = built.filter((i) => !UNCHECKED_STATUSES.has(i.verify.status));
  const unchecked = built.filter((i) => UNCHECKED_STATUSES.has(i.verify.status));
  const skipped = items.filter((i) => !i.verify && i.buildSkipReason);
  const conflicts = items.filter((i) => i.conflict === true);
  const out = [];
  out.push("");
  out.push(`## ${generatedAt.slice(0, 10)} — PR-Rohliste automatisch erzeugt (tools/pr-rohliste.mjs)`);
  out.push("");
  out.push(`- **Quelle:** ${mode === "pr" ? "GitHub-PR-Liste über gh" : "Branch-Liste statt PR-Liste (gh fehlt/nicht angemeldet)"} · Basis \`${base}\` @ \`${baseHead.slice(0, 10)}\` · Node ${process.version}.`);
  out.push(`- **Root-PWA auf main:** ${baseVerify ? `${baseVerify.status} — ${verifySummary(baseVerify)}` : "nicht gebaut"}.`);
  out.push(`- **Offen:** ${items.length} ${mode === "pr" ? "PRs" : "Branches"}; ${conflicts.length} mit Konflikt gegen main; ${items.filter((i) => i.classification.src).length} berühren src/; ${items.filter((i) => i.classification.storage).length} berühren storage/Migrationen; ${items.filter((i) => i.containedIn?.length).length} sind in einer Sammel-PR enthalten.`);
  if (data.mapping?.rows?.length) {
    const changed = data.mapping.rows.filter((r) => /^(korrigiert|ergänzt)/.test(r.result));
    out.push(`- **Zuordnung PR → Branch (${data.mapping.source}, ${data.mapping.mode === "pr" ? "gh headRefName" : "Fallback Commit-Titel"}):** ${summarizeMapping(data.mapping.rows)}.${changed.length ? ` ${changed.map((r) => `#${r.number} → \`${r.actual}\` (${r.result})`).join("; ")}.` : ""}`);
  }
  if (opts.only) {
    out.push(`- **Auswahl:** \`--only ${opts.only.join(",")}\` (nur PRs mit Empfehlung «übernehmen»). Gebaut wird immer der Branch-Head; bei Teil-PRs (z. B. #18 Fix-Teil, #11 src/-Teil) ist das mehr als die ausgewählten Dateien.`);
  }
  out.push(`- **Prüfläufe (Sparse-Cone-Worktree \`${SPARSE_DIRS.join(" ")}\` + Root-Dateien, ohne vendor/, Zeitlimit ${opts.buildTimeoutMin ?? 5} min je PR):** ${built.length ? `${checked.length} geprüft, ${unchecked.length} nicht geprüft` : `keine${opts.build === false ? " (--no-build, Build-Spalte = nicht geprüft bzw. fremder Messwert)" : ""}`}.`);
  for (const i of checked) {
    out.push(`  - #${i.number} · \`${i.branch}\` · ${stageSummary(i.verify)} · ${formatDuration(i.verify.durationMs)} · ${i.verify.install ?? "?"}`);
  }
  for (const i of unchecked) {
    out.push(`  - #${i.number} · \`${i.branch}\` · ${verifySummary(i.verify)}${i.verify.note ? ` · ${i.verify.note}` : ""}`);
  }
  if (skipped.length) {
    out.push(`- **Nicht gebaut:** ${skipped.map((i) => `#${i.number} (${i.buildSkipReason})`).join(", ")}.`);
  }
  if (built.some((i) => i.verify.status === "timeout")) {
    out.push("- **Zeitlimit-Hinweis:** spawnSync beendet auf Windows nur den Node-Prozess von verify-local; npm.cmd-Kindprozesse (tsc, vitest, vite) laufen evtl. weiter. Nach dem Lauf Task-Manager prüfen. Der Worktree wurde trotzdem entfernt.");
  }
  const fallback = items.filter((i) => i.conflictMode === "fallback");
  if (fallback.length) out.push(`- **Konfliktprüfung nur als Fallback** (merge-tree --write-tree fehlt): ${fallback.filter((i) => i.conflictFiles.length).length} von ${fallback.length} mit gemeinsam geänderten Dateien («möglicher Konflikt»).`);
  out.push(`- **Rohliste:** \`${opts.out.replace(root, "").replace(/\\/g, "/").replace(/^\//, "")}\` (Übergabe an Teil 3). Prüfzeilen oben in die PR-Tabelle, Spalte «Build», übertragen.`);
  out.push(`- **Nicht geprüft:** ${opts.only ? "alle PRs ausserhalb von --only" : "PRs mit Konflikt, ohne src/-Änderung oder in Sammel-PR enthalten"} wurden nicht gebaut; «nicht geprüft (Zeitlimit/npm ci)» ist kein Urteil über den Code; keine Geräte-/UI-Prüfung; nichts gemergt, geschlossen, kommentiert, gepusht oder gelöscht.`);
  out.push("");
  return out.join("\n");
}

// ---------------------------------------------------------------- main

/**
 * `--check`: answers the environment questions without touching anything
 * (no fetch, no prune, no worktree). Prints git version, merge-tree support,
 * gh presence/login and the current worktree list, then exits 0.
 */
function checkEnvironment() {
  const out = [];
  const gitVersion = git(["--version"]).stdout.trim() || "git nicht gefunden";
  out.push(`${gitVersion} → merge-tree --write-tree ${gitSupportsWriteTree(gitVersion) ? "verfügbar (≥ 2.38)" : "FEHLT (< 2.38), Fallback merge-base"}`);
  const auth = run("gh", ["auth", "status"]);
  if (auth.error) out.push("gh: nicht installiert → Lauf liefert Branch-Liste statt PR-Liste");
  else if (!auth.ok) out.push(`gh: installiert, aber nicht angemeldet (exit ${auth.status}) → Branch-Liste statt PR-Liste`);
  else out.push("gh: installiert und angemeldet → PR-Liste");
  const wt = git(["worktree", "list"]);
  out.push(`git worktree list:\n${wt.stdout.trim() || "(leer)"}`);
  out.push(`Eigene Worktree-Reste würden nur unter ${WORKTREE_DIR} entfernt.`);
  console.log(out.join("\n"));
  return out;
}

export function main(argv = process.argv.slice(2)) {
  const opts = parseArgs(argv);
  if (opts.check) return { check: checkEnvironment() };
  const log = [];
  const generatedAt = new Date().toISOString();

  listLeftoverWorktrees(log);
  if (opts.fetch) fetchAll(log); else log.push("fetch übersprungen (--no-fetch)");

  const baseExists = git(["rev-parse", "--verify", "--quiet", `${opts.base}^{commit}`]);
  if (!baseExists.ok) {
    console.error(`Basis ${opts.base} nicht gefunden. Erst fetch ausführen oder --base setzen.`);
    process.exit(2);
  }
  const baseHead = baseExists.stdout.trim();

  const gitVersion = git(["--version"]).stdout.trim();
  const gitSupportsMergeTree = gitSupportsWriteTree(gitVersion);
  log.push(`${gitVersion} · merge-tree --write-tree ${gitSupportsMergeTree ? "verfügbar" : "NICHT verfügbar (Fallback merge-base = «möglicher Konflikt»)"}`);

  let mode = "branches";
  let rawItems = null;
  if (ghAvailable(log)) {
    rawItems = listPullRequests(log);
    if (rawItems) mode = "pr";
  }
  if (!rawItems) rawItems = listRemoteBranches(opts.base);
  log.push(`${rawItems.length} ${mode === "pr" ? "offene PRs" : "Remote-Branches"} gefunden`);

  const items = rawItems.map((it) => analyseItem(it, opts.base, opts, gitSupportsMergeTree, log));
  markContained(items);
  const mapping = buildMapping(mode, items, loadExpectedMapping(log), log);

  let baseVerify = null;
  if (opts.buildBase) baseVerify = verifyRef("base", opts.base, false, log, opts);

  if (opts.build) {
    if (opts.only) {
      log.push(`--only ${opts.only.join(", ")}: nur diese werden gebaut (Konflikt und fehlender Branch bleiben Ausschluss; Filter «kein src/» und «in Sammel-PR» übersteuert)`);
      const unmatched = opts.only.filter((t) => !items.some((it) => matchesOnly(it, [t])));
      if (unmatched.length) {
        log.push(`--only ohne Treffer: ${unmatched.join(", ")}${mode !== "pr" ? " (Branch-Liste: Nummern sind Laufnummern, Branchnamen verwenden)" : ""}`);
      }
    }
    let built = 0;
    for (const it of items) {
      const decision = shouldBuild(it, opts, built);
      if (!decision.build) { it.buildSkipReason = decision.reason; continue; }
      built += 1;
      it.verify = verifyRef(`pr-${it.number}`, it.ref, it.classification.packageFiles, log, opts, decision.selection);
    }
  } else {
    for (const it of items) it.buildSkipReason = "--no-build";
  }

  let knownBuilds = null;
  if (existsSync(KNOWN_BUILDS_FILE)) {
    try {
      knownBuilds = JSON.parse(readFileSync(KNOWN_BUILDS_FILE, "utf8"));
      log.push(`Fremde Build-Messwerte geladen: ${Object.keys(knownBuilds.builds ?? {}).length} Branches aus ${KNOWN_BUILDS_FILE} (${knownBuilds.source ?? "ohne Quelle"})`);
    } catch (error) {
      log.push(`pr-build-messung.json nicht lesbar: ${error instanceof Error ? error.message : String(error)}`);
    }
  }

  const data = { mode, base: opts.base, baseHead, generatedAt, items, baseVerify, log, opts, knownBuilds, mapping };
  mkdirSync(dirname(opts.out), { recursive: true });
  writeFileSync(opts.out, renderMarkdown(data), "utf8");
  writeFileSync(opts.out.replace(/\.md$/, "") + ".json",
    JSON.stringify({ ...data, opts: { ...opts, out: undefined } }, null, 2) + "\n", "utf8");
  console.log(`\nRohliste geschrieben: ${opts.out}`);

  if (opts.status && existsSync(STATUS_FILE)) {
    appendFileSync(STATUS_FILE, renderStatusBlock(data), "utf8");
    console.log(`Statusblock angehängt: ${STATUS_FILE}`);
  }
  return data;
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    main();
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    process.exit(2);
  }
}
