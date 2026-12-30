/* RED UI: --vorher module for fahren.mjs — the five main pages with real data.
 *
 *   node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs \
 *     --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten \
 *     --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
 *
 * Variants: 6 pages × dark/light × top/bottom (24 per viewport) plus
 * `ernaehrung-datum-{dunkel,hell}` (nutrition header with the longest date).
 * Every variant appends one line to <aus>/hauptseiten-messung.json: scrollbar,
 * gap to nav, FAB over last content, date lines, nav labels cut or wrapped.
 *
 * Why this exists: fahren.mjs screenshots 600 ms after "load". On a cold Vite
 * dev server the module graph (and with it every CSS file, see src/main.tsx)
 * is not evaluated yet, so the result was a blank white page and a diff of
 * "empty vs. empty". This module therefore
 *   1. waits until `.app-shell` is rendered and fails loudly otherwise,
 *   2. fills demo data through the app's own seed code (dev server) or at
 *      least marks onboarding as done (built preview), never deleting data,
 *   3. opens each main page in dark and light theme, at the top and scrolled
 *      to the very bottom (the spot above the Bottom Nav / FAB).
 *
 * Only use with a throwaway browser profile — fahren.mjs creates a fresh
 * context per run, so no real user data is touched.
 */

import fs from "node:fs";
import path from "node:path";

// Output folder = fahren.mjs --aus; one JSON line per variant and viewport in
// hauptseiten-messung.json. Numbers answer the three sight questions of design
// step 4 (nav label cut, date on one line, FAB over last content) so the run
// does not depend on reading pixels alone. Every number must still be confirmed
// on the matching PNG.
const AUS = (() => {
  const i = process.argv.indexOf("--aus");
  return i > 0 ? process.argv[i + 1] : ".red-loop-anhang/hauptseiten";
})();

const PAGES = [
  ["heute", "/today"],
  ["training", "/training"],
  ["ernaehrung", "/nutrition"],
  ["fortschritt", "/progress"],
  ["mehr", "/more"],
  ["einstellungen", "/settings"],
];
const THEMES = ["dunkel", "hell"];
const POSITIONS = ["oben", "unten"];

async function waitFor(page, predicate, what, timeoutMs = 20000) {
  const start = Date.now();
  for (;;) {
    if (await page.evaluate(predicate).catch(() => false)) return;
    if (Date.now() - start > timeoutMs) {
      throw new Error(`App nicht geladen: ${what} fehlt nach ${timeoutMs} ms (kein leeres Bild machen)`);
    }
    await page.waitForTimeout(150);
  }
}

// Ready = React replaced index.html's boot fallback, shell + bottom nav are
// mounted, CSS is active, and no skeleton is left in the content area (lazy
// page chunk or Dexie live query still loading).
const appReady = () =>
  !document.querySelector(".boot-fallback") &&
  !!document.querySelector(".app-shell") &&
  !!document.querySelector("nav.bottom-nav") &&
  !document.querySelector(".app-shell__content .skeleton") &&
  getComputedStyle(document.body).backgroundColor !== "rgba(0, 0, 0, 0)";

/** Writes test data. Dev server: real seed code. Otherwise: raw IndexedDB fallback. */
async function seed(page, theme) {
  return page.evaluate(async (themeValue) => {
    try {
      const seedModule = await import("/src/services/demoData/seed.ts");
      const { settingsRepository } = await import("/src/services/storage/settingsRepository.ts");
      await seedModule.seedBaseLibrary();
      await seedModule.seedDemoData();
      await settingsRepository.updateMetadata({ onboardingCompleted: true, onboardingVersion: 1 });
      await settingsRepository.updateSettings({ theme: themeValue });
      return "demo";
    } catch {
      // Built preview: /src is not served. Mark onboarding done + theme only.
      const db = await new Promise((resolve, reject) => {
        const request = indexedDB.open("red-fit");
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      const put = (store, value) =>
        new Promise((resolve, reject) => {
          const tx = db.transaction(store, "readwrite");
          const s = tx.objectStore(store);
          const get = s.get(value.id);
          get.onsuccess = () => s.put({ ...(get.result ?? {}), ...value });
          tx.oncomplete = () => resolve();
          tx.onerror = () => reject(tx.error);
        });
      await put("metadata", {
        id: "app",
        schemaVersion: 1,
        onboardingCompleted: true,
        onboardingVersion: 1,
        demoDataSeeded: false,
      });
      await put("settings", {
        id: "settings",
        units: "metric",
        firstDayOfWeek: "monday",
        show3dPlaceholders: true,
        reducedMotion: false,
        language: "de",
        theme: themeValue,
      });
      db.close();
      return "leer";
    }
  }, theme === "hell" ? "light" : "dark");
}

const scrollToBottom = () => {
  const scrollers = [document.scrollingElement, ...document.querySelectorAll("*")].filter(
    (el) => el && el.scrollHeight > el.clientHeight + 1 && /(auto|scroll)/.test(getComputedStyle(el).overflowY),
  );
  if (document.scrollingElement) scrollers.push(document.scrollingElement);
  for (const el of scrollers) el.scrollTop = el.scrollHeight;
  return true;
};

const scrollToTop = () => {
  for (const el of [document.scrollingElement, ...document.querySelectorAll("*")]) {
    if (el && el.scrollTop) el.scrollTop = 0;
  }
  return true;
};

/** Runs before every variant: app must be up, otherwise abort. */
// Note: index.html's boot fallback <p class="boot-fallback"> is itself a child
// of #root, so "#root has a child" is true before React runs. That let the old
// check pass on the loading screen ("RED Fit lädt …" screenshots).
export default async function vorher(page) {
  await waitFor(
    page,
    () => !!document.getElementById("root")?.firstElementChild && !document.querySelector(".boot-fallback"),
    "React-Inhalt in #root (statt «RED Fit lädt …»)",
    30000,
  );
}

/** Measures what the eye should confirm on the PNG. Runs in the page. */
const messung = () => {
  const r = (n) => Math.round(n);
  const content = document.querySelector(".app-shell__content");
  const kids = content ? [...content.children] : [];
  const letzter = kids[kids.length - 1];
  const lb = letzter?.getBoundingClientRect();
  const nav = document.querySelector("nav.bottom-nav");
  const nb = nav?.getBoundingClientRect();
  const fab = document.querySelector(".fab");
  const fb = fab && getComputedStyle(fab).visibility !== "hidden" ? fab.getBoundingClientRect() : null;
  const datum = document.querySelector("button[aria-label='Nächster Tag']")?.previousElementSibling;
  const db = datum?.getBoundingClientRect();
  const dlh = datum ? parseFloat(getComputedStyle(datum).lineHeight) : NaN;
  const labels = [...document.querySelectorAll(".bottom-nav__label")].map((l) => {
    const lh = parseFloat(getComputedStyle(l).lineHeight); // NaN for "normal"
    return {
      text: l.textContent,
      fontSize: getComputedStyle(l).fontSize,
      abgeschnitten: l.scrollWidth > l.clientWidth + 0.5,
      hoehe: r(l.getBoundingClientRect().height),
      zeilen: Number.isFinite(lh) ? r(l.getBoundingClientRect().height / lh) : null,
    };
  });
  return {
    pfad: location.pathname,
    theme: document.documentElement.getAttribute("data-theme"),
    fenster: `${innerWidth}x${innerHeight}`,
    seitenhoehe: document.documentElement.scrollHeight,
    rollbalken: document.documentElement.scrollHeight > innerHeight + 1,
    inhaltKinder: kids.length,
    letzterInhaltUnten: lb ? r(lb.bottom) : null,
    navOben: nb ? r(nb.top) : null,
    luftZurNav: lb && nb ? r(nb.top - lb.bottom) : null,
    fab: fb
      ? {
          oben: r(fb.top),
          links: r(fb.left),
          luftZumInhalt: lb ? r(fb.top - lb.bottom) : null,
          letzterInhaltVerdeckt: lb ? r(lb.bottom) > r(fb.top) && r(lb.right) > r(fb.left) : null,
        }
      : null,
    datum: datum
      ? {
          text: datum.textContent,
          breite: r(db.width),
          hoehe: r(db.height),
          zeilen: Number.isFinite(dlh) ? r(db.height / dlh) : null,
          abgeschnitten: datum.scrollWidth > datum.clientWidth + 0.5,
        }
      : null,
    navLabels: labels,
  };
};

async function messe(page, variante) {
  const m = await page.evaluate(messung);
  fs.mkdirSync(AUS, { recursive: true });
  fs.appendFileSync(path.join(AUS, "hauptseiten-messung.json"), JSON.stringify({ variante, ...m }) + "\n");
  const warn = [];
  if (m.fab?.letzterInhaltVerdeckt) warn.push("FAB verdeckt letzten Inhalt");
  if (m.datum && m.datum.zeilen > 1) warn.push(`Datum auf ${m.datum.zeilen} Zeilen`);
  for (const l of m.navLabels) if (l.abgeschnitten || l.zeilen > 1) warn.push(`Nav-Label «${l.text}» ${l.abgeschnitten ? "abgeschnitten" : "umgebrochen"}`);
  console.log(`MESSUNG ${variante} ${m.fenster}: ${warn.length ? warn.join(" · ") : "ok (am Bild bestätigen)"}`);
}

async function open(page, theme, route, position, variante) {
  const origin = await page.evaluate(() => location.origin);
  await seed(page, theme);
  await page.goto(origin + route);
  await waitFor(page, appReady, ".app-shell");
  const wanted = theme === "hell" ? "light" : "dark";
  await waitFor(
    page,
    `document.documentElement.getAttribute("data-theme") === ${JSON.stringify(wanted)}`,
    `data-theme="${wanted}"`,
  );
  // Data screens load async from Dexie; give them a moment, then check route.
  await page.waitForTimeout(800);
  const pfad = await page.evaluate(() => location.pathname);
  if (pfad !== route) throw new Error(`Weitergeleitet nach ${pfad} statt ${route}`);
  await page.evaluate(position === "unten" ? scrollToBottom : scrollToTop);
  await page.waitForTimeout(300);
  if (variante) await messe(page, variante);
}

/** Nutrition: step the day picker until the longest German date label shows
 *  ("Donnerstag, 31. Dezember"), the 320px worst case for the header row. */
//  Worst case: 400 clicks × 120 ms ≈ 48 s. fahren.mjs has no per-variant
//  timeout (only 30 s for the initial goto), so this never aborts the variant;
//  it only delays the two date screenshots. Next Thursday, 31 December after
//  2026-12-30 is 2026-12-31, so normally it is a single click.
async function openNutritionDate(page, theme, variante) {
  await open(page, theme, "/nutrition", "oben");
  const target = "Donnerstag, 31. Dezember";
  for (let i = 0; i < 400; i += 1) {
    const label = await page.evaluate(
      () => document.querySelector("button[aria-label='Nächster Tag']")?.previousElementSibling?.textContent ?? "",
    );
    if (label.startsWith(target)) {
      await page.waitForTimeout(300);
      await messe(page, variante);
      return;
    }
    await page.click("button[aria-label='Nächster Tag']");
    await page.waitForTimeout(120);
  }
  throw new Error(`Datum «${target}» nach 400 Schritten nicht erreicht`);
}

export const varianten = {
  ...Object.fromEntries(
    PAGES.flatMap(([name, route]) =>
      THEMES.flatMap((theme) =>
        POSITIONS.map((position) => {
          const variante = `${name}-${theme}-${position}`;
          return [variante, (page) => open(page, theme, route, position, variante)];
        }),
      ),
    ),
  ),
  ...Object.fromEntries(
    THEMES.map((theme) => {
      const variante = `ernaehrung-datum-${theme}`;
      return [variante, (page) => openNutritionDate(page, theme, variante)];
    }),
  ),
};
