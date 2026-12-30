/* RED UI: --vorher module for fahren.mjs — the five main pages with real data.
 *
 *   node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs \
 *     --url http://localhost:5173/ --aus .red-loop-anhang/hauptseiten \
 *     --vorher scripts/red-ui/hauptseiten.mjs --fenster 320x568@2,390x844@3
 *
 * Variants: 6 pages × dark/light × top/bottom (24 per viewport) plus
 * `ernaehrung-datum-{dunkel,hell}` (nutrition header with the longest date).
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

async function open(page, theme, route, position) {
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
  const path = await page.evaluate(() => location.pathname);
  if (path !== route) throw new Error(`Weitergeleitet nach ${path} statt ${route}`);
  await page.evaluate(position === "unten" ? scrollToBottom : scrollToTop);
  await page.waitForTimeout(300);
}

/** Nutrition: step the day picker until the longest German date label shows
 *  ("Donnerstag, 31. Dezember"), the 320px worst case for the header row. */
async function openNutritionDate(page, theme) {
  await open(page, theme, "/nutrition", "oben");
  const target = "Donnerstag, 31. Dezember";
  for (let i = 0; i < 400; i += 1) {
    const label = await page.evaluate(
      () => document.querySelector("button[aria-label='Nächster Tag']")?.previousElementSibling?.textContent ?? "",
    );
    if (label.startsWith(target)) return;
    await page.click("button[aria-label='Nächster Tag']");
    await page.waitForTimeout(120);
  }
  throw new Error(`Datum «${target}» nach 400 Schritten nicht erreicht`);
}

export const varianten = {
  ...Object.fromEntries(
    PAGES.flatMap(([name, route]) =>
      THEMES.flatMap((theme) =>
        POSITIONS.map((position) => [
          `${name}-${theme}-${position}`,
          (page) => open(page, theme, route, position),
        ]),
      ),
    ),
  ),
  ...Object.fromEntries(
    THEMES.map((theme) => [`ernaehrung-datum-${theme}`, (page) => openNutritionDate(page, theme)]),
  ),
};
