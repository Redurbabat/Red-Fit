// Steps module for the RED UI screenshot script (fahren.mjs --vorher).
// Cause of the old screenshots: fahren.mjs waits only 600 ms after "load".
// On a cold Vite dev server React has not mounted by then, so index.html's
// boot fallback ("RED Fit lädt …") was photographed instead of the app.
// This module waits until the bottom nav exists and the fallback is gone,
// and fails loudly instead of producing a misleading screenshot.
//
// Usage:
//   node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:5173/today \
//     --aus .red-loop-anhang/bilder --vorher scripts/red-ui-hauptseiten.mjs \
//     --fenster 320x640@2,390x844@2

const TIMEOUT_MS = 30000;

async function waitForApp(page) {
  const started = Date.now();
  while (Date.now() - started < TIMEOUT_MS) {
    const ready = await page.evaluate(
      () =>
        document.querySelector("nav.bottom-nav") !== null &&
        document.querySelector(".boot-fallback") === null,
    );
    if (ready) {
      await page.waitForTimeout(400); // let live queries render their data
      return;
    }
    await page.waitForTimeout(250);
  }
  throw new Error("RED Fit hat nach 30 s nicht fertig geladen (bottom-nav fehlt). Kein Bild gemacht.");
}

async function open(page, route) {
  const origin = await page.evaluate(() => location.origin);
  await page.goto(origin + route, { waitUntil: "load", timeout: TIMEOUT_MS });
  await waitForApp(page);
}

export default waitForApp;

export const varianten = {
  heute: (page) => open(page, "/today"),
  training: (page) => open(page, "/training"),
  ernaehrung: (page) => open(page, "/nutrition"),
  fortschritt: (page) => open(page, "/progress"),
  mehr: (page) => open(page, "/more"),
};
