#!/usr/bin/env node
/**
 * RED Fit — per-file comparison of the src/ files of one PR branch against main.
 * Built for the Auftrag «#11 src/-Dateien gegen gemergtes #10 abgleichen»: every
 * src/ file of the branch gets one of the three verdicts the Auftrag asks for —
 * «schon in main», «abweichend, aber überholt», «noch nützlich» — plus the
 * evidence (hunks, markers) the verdict rests on. Nothing is merged or changed.
 *
 *   node tools/pr11-src-abgleich.mjs [--pr 11] [--branch agent/redfit-02-red-morph-ui]
 *        [--base origin/main] [--merged-pr 10]
 *        [--out .red-loop-anhang/pr11-src-abgleich.gemessen.md]
 *        [--no-fetch] [--no-status] [--check]
 *
 * Sequence:
 *   1. git fetch --all --prune                          (unless --no-fetch)
 *   2. gh pr view <pr> --json headRefName               (fallback: --branch)
 *   3. git merge-base, rev-list counts, and whether the merge commit of
 *      --merged-pr (#10) is an ancestor of the branch (based before/after #10)
 *   4. git diff --name-status -M base...origin/<branch> -- src/
 *      → the measured file list; the five files named in the Auftrag are marked,
 *        every further file is «die sechste Datei aus der Rohliste» (measured, not guessed)
 *   5. per file: git show <ref>:<file> on both sides, git diff --quiet base ref -- <file>
 *      («schon in main» = branch content identical to main), git diff -U0 base...ref
 *      → hunks, each tagged: Selektor-Fix (literal «\n» split into two lines),
 *        nur «as const», schon in main (added lines already present on main), andere.
 *      New test files: markup markers (classes, attributes, aria values) from the
 *      test are looked up in the component source ON MAIN, so a test written
 *      against older markup is reported as «anpassen», not blindly as useful.
 *   6. writes .md + .json under .red-loop-anhang/ and appends a status block with the
 *      finished text for the column «umbauen: was davon» to obsidian/08-STATUS-UND-TESTS.md
 *      (unless --no-status).
 *
 * Read-only towards git: no checkout, no merge, no worktree, no push.
 * Pure helpers are exported and covered by tools/pr11-src-abgleich.selftest.mjs.
 */
import { spawnSync } from "node:child_process";
import { appendFileSync, existsSync, mkdirSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const STATUS_FILE = join(root, "obsidian", "08-STATUS-UND-TESTS.md");

export const DEFAULTS = Object.freeze({
  pr: 11,
  branch: "agent/redfit-02-red-morph-ui",
  base: "origin/main",
  mergedPr: 10,
  out: ".red-loop-anhang/pr11-src-abgleich.gemessen.md",
});

/** The five src/ files the Auftrag names; every further measured src/ file is «die sechste». */
export const NAMED_FILES = Object.freeze([
  "src/components/feedback/Modal.tsx",
  "src/components/layout/BottomNav.test.tsx",
  "src/components/ui/Button.test.tsx",
  "src/styles/components.css",
  "src/styles/mobile.css",
]);

/**
 * Markers a test may query that never appear in the component source because a
 * framework renders them (react-router NavLink sets aria-current="page", href).
 */
export const KNOWN_FRAMEWORK_MARKERS = Object.freeze(["aria-current", "page", "href"]);

export const VERDICTS = Object.freeze({
  inMain: "schon in main",
  outdated: "abweichend, aber überholt",
  useful: "noch nützlich",
  usefulAdapt: "noch nützlich, anpassen",
  partly: "teils nützlich",
  deleted: "löscht die Datei",
  review: "abweichend, Zusatz einzeln bewerten",
  newFile: "neu auf dem Branch",
});

// ---------------------------------------------------------------- pure helpers

export function parseArgs(argv) {
  const args = { ...DEFAULTS, fetch: true, status: true, check: false };
  const needValue = (flag, i) => {
    const v = argv[i + 1];
    if (v === undefined || v.startsWith("--")) throw new Error(`Usage: ${flag} needs a value`);
    return v;
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    switch (a) {
      case "--pr": args.pr = Number(needValue(a, i++)); break;
      case "--branch": args.branch = needValue(a, i++); break;
      case "--base": args.base = needValue(a, i++); break;
      case "--merged-pr": args.mergedPr = Number(needValue(a, i++)); break;
      case "--out": args.out = needValue(a, i++); break;
      case "--no-fetch": args.fetch = false; break;
      case "--no-status": args.status = false; break;
      case "--check": args.check = true; break;
      default: throw new Error(`Usage: unknown argument ${a}`);
    }
  }
  if (!Number.isFinite(args.pr) || !Number.isFinite(args.mergedPr)) {
    throw new Error("Usage: --pr and --merged-pr need numbers");
  }
  return args;
}

/** Splits command output into trimmed, non-empty lines (tabs inside a line survive). */
export function lines(text) {
  return (text ?? "").split(/\r?\n/).map((l) => l.trim()).filter(Boolean);
}

/** Escapes a value for a Markdown table cell (pipes and line breaks). */
export function cell(value) {
  return String(value ?? "").replace(/\r?\n/g, " ").replace(/\|/g, "\\|");
}

/** `src/a/B.test.tsx` → `src/a/B.tsx`; non-test paths → null. */
export function sourceFileFor(testFile) {
  const m = String(testFile ?? "").match(/^(.*)\.(test|spec)\.([cm]?[jt]sx?)$/);
  return m ? `${m[1]}.${m[3]}` : null;
}

/**
 * `git diff --name-status -M` → [{ status, path, oldPath?, score? }].
 * Lines: "M\tpath", "A\tpath", "D\tpath", "R097\told\tnew".
 */
export function parseNameStatus(text) {
  return lines(text)
    .map((l) => {
      const parts = l.split("\t");
      const code = parts[0] ?? "";
      const status = code.charAt(0);
      if ((status === "R" || status === "C") && parts.length >= 3) {
        return { status, oldPath: parts[1], path: parts[2], score: Number(code.slice(1)) || null };
      }
      return { status, path: parts[1] };
    })
    .filter((e) => e.status && e.path);
}

/** Unified diff text → hunks [{ header, removed, added, context }]; file headers are skipped. */
export function parseUnifiedDiff(text) {
  const hunks = [];
  let current = null;
  for (const raw of String(text ?? "").split(/\r?\n/)) {
    if (raw.startsWith("@@")) {
      current = { header: raw, removed: [], added: [], context: [] };
      hunks.push(current);
      continue;
    }
    if (raw.startsWith("diff --git")) { current = null; continue; }
    if (!current || raw.startsWith("\\")) continue;
    if (raw.startsWith("+")) current.added.push(raw.slice(1));
    else if (raw.startsWith("-")) current.removed.push(raw.slice(1));
    else if (raw.startsWith(" ")) current.context.push(raw.slice(1));
  }
  return hunks;
}

/**
 * The known #11 fix: a selector line that contains a literal backslash-n
 * («.btn:active,\n.btn[data-pressed]») is split into real lines. True only when
 * the added lines are exactly the removed text split at the literal «\n».
 */
export function isEscapedNewlineFix(hunk) {
  if (!hunk?.removed?.length || !hunk?.added?.length) return false;
  const removedText = hunk.removed.join("\n");
  if (!removedText.includes("\\n")) return false;
  const expected = removedText.split("\\n").map((s) => s.trim()).filter(Boolean);
  const actual = hunk.added.map((s) => s.trim()).filter(Boolean);
  return expected.length === actual.length && expected.every((l, i) => l === actual[i]);
}

/** True when the hunk only appends « as const» to otherwise unchanged lines. */
export function isAsConstOnlyHunk(hunk) {
  if (!hunk?.added?.length || hunk.removed.length !== hunk.added.length) return false;
  let changed = false;
  for (let i = 0; i < hunk.added.length; i++) {
    const stripped = hunk.added[i].replace(/ as const\b/g, "");
    if (stripped !== hunk.removed[i]) return false;
    if (stripped !== hunk.added[i]) changed = true;
  }
  return changed;
}

/** True when every meaningful added line (trimmed, > 3 chars) already exists on main. */
export function isAlreadyInBase(hunk, baseContent) {
  if (!baseContent || !hunk?.added?.length) return false;
  const meaningful = hunk.added.map((l) => l.trim()).filter((l) => l.length > 3);
  if (!meaningful.length) return false;
  const baseLines = new Set(baseContent.split(/\r?\n/).map((l) => l.trim()));
  return meaningful.every((l) => baseLines.has(l));
}

/** Hunk tag in priority order: selector-fix · as-const · in-main · other. */
export function tagHunk(hunk, baseContent) {
  if (isEscapedNewlineFix(hunk)) return "selector-fix";
  if (isAsConstOnlyHunk(hunk)) return "as-const";
  if (isAlreadyInBase(hunk, baseContent)) return "in-main";
  return "other";
}

/** CSS selector → class names, attribute names and quoted attribute values. */
export function selectorMarkers(selector) {
  const markers = new Set();
  const text = String(selector ?? "");
  for (const m of text.matchAll(/\[([\w-]+)(?:[~|^$*]?=\s*(?:'([^']*)'|"([^"]*)"|([^\]\s]+)))?]/g)) {
    markers.add(m[1]);
    const value = m[2] ?? m[3] ?? m[4];
    if (value) markers.add(value);
  }
  const withoutAttrs = text.replace(/\[[^\]]*]/g, "");
  for (const m of withoutAttrs.matchAll(/\.(-?[_a-zA-Z][\w-]*)/g)) markers.add(m[1]);
  return [...markers];
}

const CALL_RE = /\b(querySelectorAll|querySelector|closest|matches|getByRole|getAllByRole|getByLabelText|getAllByLabelText|getByTestId|toHaveClass|toHaveAttribute|getAttribute|hasAttribute)\(\s*(['"`])((?:\\.|(?!\2)[^\\])*)\2/g;

/** Markup markers a test queries (sorted, unique). Template strings with ${} are skipped. */
export function extractMarkers(source) {
  const markers = new Set();
  for (const m of String(source ?? "").matchAll(CALL_RE)) {
    const [, call, , text] = m;
    if (!text || text.includes("${")) continue;
    if (/^(querySelectorAll|querySelector|closest|matches)$/.test(call)) {
      for (const s of selectorMarkers(text)) markers.add(s);
    } else {
      markers.add(text);
    }
  }
  return [...markers].sort();
}

/**
 * Looks every marker up in the component source on main. `dynamic` = not found
 * verbatim, but its prefix up to the last «--»/«__» is (class built from a
 * template like `btn--${variant}`); only `missing` counts against the test.
 */
export function checkMarkers(markers, sourceText, known = KNOWN_FRAMEWORK_MARKERS) {
  const corpus = sourceText ?? "";
  const found = [];
  const dynamic = [];
  const missing = [];
  for (const m of markers ?? []) {
    if (corpus.includes(m) || known.includes(m)) { found.push(m); continue; }
    const prefix = m.match(/^(.*?(?:--|__))[\w-]+$/);
    if (prefix && corpus.includes(prefix[1])) { dynamic.push(m); continue; }
    missing.push(m);
  }
  return { found, dynamic, missing };
}

/** Number of `it(` / `test(` cases in a source text. */
export function countTests(text) {
  return (String(text ?? "").match(/^\s*(?:it|test)(?:\.(?:skip|only|each|todo))?\s*\(/gm) ?? []).length;
}

/** Measured file list vs the five named files → which are named, which is «die sechste». */
export function splitExpected(files, named = NAMED_FILES) {
  const set = new Set(files);
  return {
    named: named.filter((f) => set.has(f)),
    missingNamed: named.filter((f) => !set.has(f)),
    extra: files.filter((f) => !named.includes(f)),
  };
}

const markerSummary = (markers, check) => {
  const parts = [`${markers.length} Markup-Marker: ${check.found.length} auf main gefunden`];
  if (check.dynamic.length) parts.push(`${check.dynamic.length} nur als Präfix (dynamische Klasse): ${check.dynamic.join(", ")}`);
  if (check.missing.length) parts.push(`fehlen auf main: ${check.missing.join(", ")}`);
  return parts.join("; ");
};

/**
 * Verdict for one src/ file. Input: { path, status, identicalToBase, hunks,
 * baseContent, branchContent, componentSource }. Output: { verdict, take, evidence[] }.
 * Pure, tested.
 */
export function classifyFile(entry) {
  const {
    path, status, identicalToBase = false, hunks = [],
    baseContent = null, branchContent = null, componentSource = null,
  } = entry;
  const isTest = /\.(test|spec)\.[cm]?[jt]sx?$/.test(path);
  const evidence = [];

  if (status === "D") {
    return { verdict: VERDICTS.deleted, take: "nichts übernehmen; die Datei auf main bleibt", evidence: ["Branch löscht die Datei"] };
  }
  if (status !== "A" && identicalToBase) {
    return { verdict: VERDICTS.inMain, take: "nichts", evidence: ["Inhalt auf Branch und main identisch (git diff base ref -- Datei ist leer)"] };
  }

  if (status === "A") {
    if (!isTest) {
      return { verdict: VERDICTS.newFile, take: "ganze Datei lesen, nicht blind übernehmen", evidence: [`${lines(branchContent).length} Zeilen, keine Entsprechung auf main`] };
    }
    const markers = extractMarkers(branchContent);
    const check = checkMarkers(markers, componentSource);
    evidence.push(`${countTests(branchContent)} Testfälle, ${markerSummary(markers, check)}`);
    if (componentSource === null) {
      evidence.push("Komponente auf main nicht gefunden, Marker nicht prüfbar");
      return { verdict: VERDICTS.usefulAdapt, take: "Test gegen das heutige Markup prüfen, Komponente fehlt auf main", evidence };
    }
    if (check.missing.length === 0) {
      return { verdict: VERDICTS.useful, take: "Datei ganz übernehmen (git show), danach Testlauf", evidence };
    }
    return {
      verdict: VERDICTS.usefulAdapt,
      take: `Test an das heutige Markup anpassen (${check.missing.length} Marker fehlen auf main), nicht die Komponente`,
      evidence,
    };
  }

  const tagged = hunks.map((h) => ({ hunk: h, tag: tagHunk(h, baseContent) }));
  const byTag = (t) => tagged.filter((x) => x.tag === t);
  const n = { fix: byTag("selector-fix").length, asConst: byTag("as-const").length, inMain: byTag("in-main").length, other: byTag("other").length };
  evidence.push(`${hunks.length} Hunks (-U0): ${n.fix} Selektor-Fix (\\n), ${n.asConst} nur as const, ${n.inMain} schon in main, ${n.other} andere`);
  const glassLost = Boolean(baseContent && /GlassSurface/.test(baseContent) && branchContent && !/GlassSurface/.test(branchContent));
  if (glassLost) evidence.push("Branch-Datei kennt GlassSurface nicht, main nach #10 schon: ganze Übernahme würde #10 rückgängig machen");
  const headers = (t) => byTag(t).map((x) => x.hunk.header).join(" ");

  if (hunks.length === 0) {
    return { verdict: VERDICTS.inMain, take: "nichts", evidence: [...evidence, "kein Hunk im Diff"] };
  }
  if (n.other === 0 && n.inMain === hunks.length) {
    return { verdict: VERDICTS.inMain, take: "nichts; alle hinzugefügten Zeilen stehen schon auf main", evidence };
  }
  if (n.other === 0 && n.fix > 0 && n.asConst === 0) {
    return { verdict: VERDICTS.useful, take: `nur die ${n.fix} Selektor-Hunks als Zeilen-Patch (${headers("selector-fix")})`, evidence };
  }
  if (n.other === 0 && n.asConst > 0 && n.fix === 0) {
    return { verdict: VERDICTS.outdated, take: `optionaler Ein-Wort-Patch «as const» (${headers("as-const")}); kein Effekt auf Build`, evidence };
  }
  if (n.other === 0) {
    return { verdict: VERDICTS.partly, take: `${n.fix} Selektor-Hunks als Zeilen-Patch (${headers("selector-fix")}); as const optional`, evidence };
  }
  if (isTest) {
    const addedText = byTag("other").flatMap((x) => x.hunk.added).join("\n");
    const markers = extractMarkers(addedText);
    const check = checkMarkers(markers, componentSource);
    const added = countTests(addedText);
    evidence.push(`${added} neue Testfälle in den anderen Hunks, ${markerSummary(markers, check)}`);
    return {
      verdict: check.missing.length ? VERDICTS.usefulAdapt : VERDICTS.partly,
      take: `${added} neue Testfälle einzeln übertragen (${headers("other")}), bestehende Fälle behalten${check.missing.length ? `; ${check.missing.length} Marker an heutiges Markup anpassen` : ""}`,
      evidence,
    };
  }
  return {
    verdict: VERDICTS.review,
    take: `${n.other} Hunks ohne bekanntes Muster im Diff lesen (${headers("other")})${n.fix ? `; ${n.fix} Selektor-Hunks nützlich (${headers("selector-fix")})` : ""}${glassLost ? "; nie ganze Datei übernehmen" : ""}`,
    evidence,
  };
}

/** Text for the Obsidian column «umbauen: was davon», grouped by verdict. */
export function renderColumn(files) {
  if (!files?.length) return "keine src/-Datei im Diff";
  const order = [VERDICTS.inMain, VERDICTS.outdated, VERDICTS.useful, VERDICTS.partly, VERDICTS.usefulAdapt, VERDICTS.review, VERDICTS.newFile, VERDICTS.deleted];
  const groups = new Map();
  for (const f of files) {
    const key = f.result.verdict;
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(f);
  }
  const keys = [...groups.keys()].sort((a, b) => {
    const ia = order.indexOf(a);
    const ib = order.indexOf(b);
    return (ia === -1 ? 99 : ia) - (ib === -1 ? 99 : ib);
  });
  return keys
    .map((k) => `**${k}:** ${groups.get(k).map((f) => `\`${f.path}\` (${f.result.take})`).join("; ")}`)
    .join(" · ");
}

const STATUS_WORD = { A: "neu", M: "geändert", D: "gelöscht", R: "umbenannt", C: "kopiert" };

export function renderMarkdown(r) {
  const out = [];
  out.push(`# PR #${r.pr}: src/-Dateien gegen ${r.base} (gemessen)`);
  out.push("");
  out.push(`Gemessen am ${r.date} mit \`node tools/pr11-src-abgleich.mjs\` in \`${r.cwd}\` (HEAD \`${r.head}\`).`);
  out.push(`Basis \`${r.base}\` = \`${r.baseSha}\`. Branch = \`${r.branch}\` (${r.branchSource}) = \`${r.refSha}\`, ${r.ahead} Commits vor und ${r.behind} hinter der Basis, merge-base \`${r.mergeBase}\`.`);
  out.push(r.merged.sha
    ? `Merge von #${r.mergedPr} auf der Basis: \`${r.merged.sha}\` («${r.merged.subject}») — ${r.merged.inBranch ? `**im Branch enthalten**, der Branch basiert also nach #${r.mergedPr}` : `**nicht im Branch**, der Branch basiert vor #${r.mergedPr}; Dateien aus #${r.mergedPr} dürfen nie ganz übernommen werden`}.`
    : `Merge von #${r.mergedPr} auf der Basis: nicht gefunden (${r.merged.note}); Lage des Branches zu #${r.mergedPr} offen.`);
  out.push("Regeln: nichts gemergt, geändert, gepusht oder gelöscht. Nur gelesen.");
  out.push("");
  out.push("## 1. Dateiliste (`git diff --name-status -M base...origin/<branch> -- src/`)");
  out.push("");
  out.push(`Branch gesamt ${r.allFiles.length} Dateien, davon ${r.files.length} unter \`src/\`, ${r.allFiles.filter((f) => f.startsWith("vendor/")).length} unter \`vendor/\`.`);
  out.push("");
  out.push("| Datei | Status | im Auftrag genannt |");
  out.push("|---|---|---|");
  for (const f of r.files) {
    const named = NAMED_FILES.includes(f.path) ? "ja" : "**nein → die sechste Datei aus der Rohliste**";
    out.push(`| \`${cell(f.path)}\`${f.oldPath ? ` (vorher \`${cell(f.oldPath)}\`)` : ""} | ${STATUS_WORD[f.status] ?? f.status} | ${named} |`);
  }
  if (r.files.length === 0) out.push("| – | – | keine src/-Datei im Diff |");
  if (r.expectation.missingNamed.length) {
    out.push("");
    out.push(`**Im Auftrag genannt, aber nicht im Diff:** ${r.expectation.missingNamed.map((f) => `\`${f}\``).join(", ")}.`);
  }
  out.push("");
  out.push("## 2. Urteil je Datei");
  out.push("");
  out.push("Urteile: «schon in main» = Branch-Inhalt identisch mit main oder alle Zeilen schon da · «abweichend, aber überholt» = nur Typ-Härtung ohne Effekt · «noch nützlich» = Selektor-Fix oder passender Test · «anpassen»/«einzeln bewerten» = Diff lesen, nie ganze Datei holen.");
  out.push("");
  out.push("| Datei | Status | Urteil | Was davon, wie | Belege |");
  out.push("|---|---|---|---|---|");
  for (const f of r.files) {
    out.push(`| \`${cell(f.path)}\` | ${STATUS_WORD[f.status] ?? f.status} | **${cell(f.result.verdict)}** | ${cell(f.result.take)} | ${cell(f.result.evidence.join(" · "))} |`);
  }
  if (r.files.length === 0) out.push("| – | – | – | – | – |");
  out.push("");
  out.push("## 3. Spalte «umbauen: was davon» (fertiger Text)");
  out.push("");
  out.push(renderColumn(r.files));
  out.push("");
  out.push("## 4. Diff-Auszüge (`git diff -U0 base...origin/<branch> -- <Datei>`)");
  for (const f of r.files) {
    out.push("");
    out.push(`### \`${f.path}\``);
    out.push("");
    const diffLines = (f.diffText ?? "").split(/\r?\n/).filter((l) => l !== "");
    if (f.status === "A") {
      out.push(`Neue Datei, ${f.branchLines} Zeilen; Komponente auf main: ${f.sourcePath ? `\`${f.sourcePath}\` ${f.componentFound ? "gefunden" : "FEHLT"}` : "–"}. Erste 60 Zeilen:`);
      out.push("");
      out.push("```");
      out.push(...diffLines.filter((l) => l.startsWith("+") && !l.startsWith("+++")).slice(0, 60).map((l) => l.slice(1)));
      out.push("```");
      continue;
    }
    out.push("```");
    out.push(...(diffLines.length ? diffLines.slice(0, 120) : ["(leer)"]));
    if (diffLines.length > 120) out.push(`… ${diffLines.length - 120} weitere Zeilen`);
    out.push("```");
  }
  out.push("");
  out.push("## 5. Nicht geprüft");
  out.push("");
  out.push("- Ob die Tests aus dem Branch auf main grün laufen (kein Vitest-Lauf in diesem Werkzeug).");
  out.push("- Ob die CSS-Selektoren im Browser wirken (keine Bilder).");
  out.push("- Marker-Prüfung ist Textsuche in der Komponente auf main, keine gerenderte DOM-Prüfung.");
  out.push("");
  out.push("## 6. Protokoll");
  out.push("");
  out.push("```");
  out.push(...r.log);
  out.push("```");
  out.push("");
  return out.join("\n");
}

export function renderStatusBlock(r) {
  const out = [];
  out.push("");
  out.push(`## ${r.date} — #${r.pr} src/-Dateien gegen ${r.base} gemessen (tools/pr11-src-abgleich.mjs)`);
  out.push("");
  out.push(`- **Gemessen:** Basis \`${r.base}\` @ \`${r.baseSha}\`, Branch \`${r.branch}\` @ \`${r.refSha}\` (${r.branchSource}), merge-base \`${r.mergeBase}\`; Branch ${r.merged.sha ? (r.merged.inBranch ? `enthält den Merge von #${r.mergedPr}` : `basiert **vor** dem Merge von #${r.mergedPr}`) : `Lage zu #${r.mergedPr} nicht bestimmbar (${r.merged.note})`}.`);
  out.push(`- **Dateiliste:** ${r.files.length} src/-Dateien aus \`git diff --name-status\`: ${r.files.map((f) => `\`${f.path}\` (${STATUS_WORD[f.status] ?? f.status})`).join(", ") || "keine"}. Sechste Datei (nicht im Auftrag genannt): ${r.expectation.extra.length ? r.expectation.extra.map((f) => `\`${f}\``).join(", ") : "keine"}${r.expectation.missingNamed.length ? `; im Auftrag genannt, aber nicht im Diff: ${r.expectation.missingNamed.map((f) => `\`${f}\``).join(", ")}` : ""}.`);
  out.push("- **Urteil je Datei:**");
  for (const f of r.files) out.push(`  - \`${f.path}\`: **${f.result.verdict}** — ${f.result.take}. Belege: ${f.result.evidence.join(" · ")}`);
  if (!r.files.length) out.push("  - keine src/-Datei im Diff");
  out.push(`- **Spalte «umbauen: was davon» (in die PR-Tabelle übertragen):** ${renderColumn(r.files)}`);
  out.push(`- **Volltext:** \`${r.outRel}\` (+ .json).`);
  out.push("- **Nicht geprüft:** Testlauf der Branch-Tests auf main; Wirkung der CSS-Selektoren im Browser; Marker-Prüfung ist Textsuche, keine DOM-Prüfung. Nichts gemergt, geändert, gepusht oder gelöscht.");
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
const ghBin = process.platform === "win32" ? "gh.exe" : "gh";

function resolveBranch(args, log) {
  const gh = run(ghBin, ["pr", "view", String(args.pr), "--json", "headRefName,title"]);
  if (gh.ok) {
    try {
      const data = JSON.parse(gh.stdout);
      log.push(`gh pr view ${args.pr}: ${data.headRefName} («${data.title}»)`);
      return { branch: data.headRefName, source: "gh pr view" };
    } catch {
      log.push(`gh pr view ${args.pr}: Antwort nicht lesbar, nehme --branch`);
    }
  } else {
    log.push(`gh pr view ${args.pr}: nicht verfügbar (${gh.error?.code ?? `exit ${gh.status}`}), nehme --branch ${args.branch}`);
  }
  return { branch: args.branch, source: "--branch (gh nicht verfügbar)" };
}

/** Merge commit of PR <n> on the base: merge commit first, squash commit «(#n)» as fallback. */
function findMergeCommit(base, prNumber, ref, log) {
  const attempts = [
    ["log", base, "--merges", "-E", `--grep=#${prNumber}($|[^0-9])`, "--format=%H%x09%s", "-1"],
    ["log", base, "-E", `--grep=\\(#${prNumber}\\)`, "--format=%H%x09%s", "-1"],
  ];
  for (const a of attempts) {
    const r = git(a);
    const line = lines(r.stdout)[0];
    if (r.ok && line) {
      const [sha, ...subject] = line.split("\t");
      const inBranch = git(["merge-base", "--is-ancestor", sha, ref]).ok;
      log.push(`Merge #${prNumber}: ${sha.slice(0, 10)} «${subject.join("\t")}» — ${inBranch ? "im Branch enthalten" : "nicht im Branch"}`);
      return { sha: sha.slice(0, 10), subject: subject.join("\t"), inBranch };
    }
  }
  log.push(`Merge #${prNumber}: kein Commit mit «#${prNumber}» im Titel auf ${base}`);
  return { sha: null, subject: null, inBranch: null, note: `kein Commit mit «#${prNumber}» im Titel auf ${base}` };
}

function show(ref, path) {
  const r = git(["show", `${ref}:${path}`]);
  return r.ok ? r.stdout : null;
}

function analyseFile(entry, base, ref, log) {
  const { path, status } = entry;
  const branchContent = status === "D" ? null : show(ref, path);
  const baseContent = status === "A" ? null : show(base, entry.oldPath ?? path);
  const identicalToBase = status !== "A" && status !== "D"
    && git(["diff", "--quiet", base, ref, "--", path]).status === 0;
  const diffText = git(["diff", "-U0", `${base}...${ref}`, "--", path]).stdout;
  const hunks = parseUnifiedDiff(diffText);
  const sourcePath = sourceFileFor(path);
  const componentSource = sourcePath ? show(base, sourcePath) : null;
  const result = classifyFile({ path, status, identicalToBase, hunks, baseContent, branchContent, componentSource });
  log.push(`${path}: ${STATUS_WORD[status] ?? status}, ${hunks.length} Hunks, identisch mit Basis: ${identicalToBase ? "ja" : "nein"} → ${result.verdict}`);
  return {
    ...entry,
    identicalToBase,
    hunks,
    diffText,
    sourcePath,
    componentFound: componentSource !== null,
    branchLines: lines(branchContent).length,
    result,
  };
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  const log = [];

  if (args.check) {
    const v = git(["--version"]);
    const gh = run(ghBin, ["auth", "status"]);
    console.log(`git: ${v.stdout.trim() || v.error?.code}`);
    console.log(`gh: ${gh.ok ? "angemeldet" : gh.error?.code ?? `exit ${gh.status}`}`);
    console.log(`HEAD: ${git(["rev-parse", "--short", "HEAD"]).stdout.trim()}`);
    for (const ref of [args.base, `origin/${args.branch}`]) {
      console.log(`${ref}: ${git(["rev-parse", "--verify", "--quiet", ref]).ok ? "vorhanden" : "FEHLT (git fetch)"}`);
    }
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
  if (!baseSha) throw new Error(`Basis ${args.base} nicht auflösbar. Zuerst git fetch.`);
  log.push(`${args.base} = ${baseSha}, HEAD = ${head}`);

  const { branch, source: branchSource } = resolveBranch(args, log);
  const ref = `origin/${branch}`;
  if (!git(["rev-parse", "--verify", "--quiet", ref]).ok) {
    throw new Error(`${ref} nicht vorhanden (auch nach fetch). Branchname prüfen: gh pr view ${args.pr} --json headRefName`);
  }
  const refSha = git(["rev-parse", "--short", ref]).stdout.trim();
  const mergeBase = git(["rev-parse", "--short", lines(git(["merge-base", args.base, ref]).stdout)[0] ?? ""]).stdout.trim() || "unbekannt";
  const ahead = Number(lines(git(["rev-list", "--count", `${args.base}..${ref}`]).stdout)[0] ?? 0);
  const behind = Number(lines(git(["rev-list", "--count", `${ref}..${args.base}`]).stdout)[0] ?? 0);
  log.push(`${ref} = ${refSha}, merge-base ${mergeBase}, ${ahead} vor / ${behind} hinter ${args.base}`);

  const merged = findMergeCommit(args.base, args.mergedPr, ref, log);
  const allFiles = lines(git(["diff", "--name-only", `${args.base}...${ref}`]).stdout);
  const entries = parseNameStatus(git(["diff", "--name-status", "-M", `${args.base}...${ref}`, "--", "src/"]).stdout);
  log.push(`Diff ${args.base}...${ref}: ${allFiles.length} Dateien, davon ${entries.length} unter src/`);
  const expectation = splitExpected(entries.map((e) => e.path));
  const files = entries.map((e) => analyseFile(e, args.base, ref, log));

  const outPath = resolve(root, args.out);
  const report = {
    date: new Date().toISOString().slice(0, 10),
    cwd: root.replace(/\\/g, "/"),
    head, base: args.base, baseSha, pr: args.pr, branch, branchSource, refSha, mergeBase, ahead, behind,
    mergedPr: args.mergedPr, merged, allFiles, expectation, files, log,
    outRel: outPath.replace(root, "").replace(/\\/g, "/").replace(/^\//, ""),
  };

  mkdirSync(dirname(outPath), { recursive: true });
  writeFileSync(outPath, renderMarkdown(report), "utf8");
  writeFileSync(outPath.replace(/\.md$/, ".json"), JSON.stringify(report, null, 2), "utf8");
  console.log(renderMarkdown(report));
  console.log(`\nGeschrieben: ${outPath} (+ .json)`);
  if (args.status && existsSync(STATUS_FILE)) {
    appendFileSync(STATUS_FILE, renderStatusBlock(report), "utf8");
    console.log(`Statusblock angehängt: ${STATUS_FILE}`);
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    main();
  } catch (err) {
    console.error(err instanceof Error ? err.message : String(err));
    process.exit(1);
  }
}
