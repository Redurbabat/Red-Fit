/* RED-UI-Sichtprüfung Bottom Nav (Design Schritt 2). Nur Test, ändert nichts in src/.
   Versioniert unter tools/, damit der Lauf nachvollziehbar ist (vorher untracked in .red-loop-anhang/).
   ESLint prüft nur **\/*.{ts,tsx}, diese Datei fällt nicht unter `npm run lint`.
   Lauf (App vorher mit `npm run build && npm run preview` starten, Port aus der Ausgabe nehmen):
     node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today \
       --aus .red-loop-anhang/nav-bilder --projekt . --vorher tools/nav-pruefung.mjs \
       --fenster 320x568@2,390x844@3
   Danach dasselbe mit --ruhig (prefers-reduced-motion) und --aus .red-loop-anhang/nav-bilder-ruhig,
   und beides noch einmal mit --url http://localhost:4173/nutrition und /settings, je mit EIGENEM
   --aus (z. B. nav-bilder-nutrition): Bildnamen enthalten die URL nicht, und nav-messung.json wird
   je Lauf geleert. (Settings zeigt den Segment-Schalter mit dem neuen Radius 10px.)
   Die Varianten *-ruhig-druck setzen data-reduced-motion und data-pressed selbst, brauchen also kein --ruhig.
   Fehlt die Nav nach 15 s, steht der Grund als variante "laden" in nav-messung.json (weisses Bild = Ladefehler).
   Messwerte landen in <aus>/nav-messung.json (eine JSON-Zeile je Variante und Fenster). */
import fs from 'node:fs';
import path from 'node:path';

const AUS = (() => {
  const i = process.argv.indexOf('--aus');
  return i > 0 ? process.argv[i + 1] : '.red-loop-anhang/nav-bilder';
})();
const RUHIG = process.argv.includes('--ruhig');
const MESSDATEI = path.join(AUS, 'nav-messung.json');

/* fahren.mjs importiert dieses Modul genau einmal je Lauf. Hier leeren, nicht im
   Default-Export (der läuft je Variante und Fenster). Sonst hängt jeder Lauf 20 Zeilen
   an die alten an, und wer nach einem Fix neu misst, liest alte und neue Werte gemischt. */
fs.mkdirSync(AUS, { recursive: true });
fs.rmSync(MESSDATEI, { force: true });

const setzeTheme = (theme) => async (page) => {
  await page.evaluate((t) => document.documentElement.setAttribute('data-theme', t), theme);
  await page.waitForTimeout(150);
};

/* Kompakt wird echt erreicht: nach unten scrollen. Ist die Seite zu kurz, wird ein
   Abstandshalter VOR dem letzten echten Kind von .app-shell__content eingefügt. So liegt
   der letzte echte Inhalt weiter am Seitenende und «verdeckt» bleibt aussagekräftig.
   Gibt es keinen Inhalt, kommt der Halter an body und «verdeckt» wird null (nicht verwertbar). */
const kompakt = async (page) => {
  const platzhalter = await page.evaluate(() => {
    const kurz = document.documentElement.scrollHeight <= innerHeight + 200;
    if (!kurz) return 'keiner';
    const d = document.createElement('div');
    d.id = 'nav-pruefung-platzhalter';
    d.style.height = '2000px';
    const inhalt = document.querySelector('.app-shell__content');
    const letztes = inhalt?.lastElementChild;
    if (inhalt && letztes) {
      inhalt.insertBefore(d, letztes);
      return 'vor-letztem-inhalt';
    }
    document.body.appendChild(d);
    return 'body';
  });
  for (let y = 100; y <= 900; y += 100) {
    await page.evaluate((v) => window.scrollTo(0, v), y);
    await page.waitForTimeout(60);
  }
  await page.waitForTimeout(400);
  return platzhalter;
};

/* Gedrückt: Maus runter auf das erste NICHT gewählte Item, nicht loslassen, dann Bild.
   So ist im Bild der Druck-Zustand zu sehen und nicht ein Wechsel der Selektion. */
const druecke = async (page) => {
  const r = await page.evaluate(() => {
    const items = [...document.querySelectorAll('.bottom-nav__item')];
    const i = items.findIndex((a) => a.getAttribute('aria-current') !== 'page' && !a.classList.contains('active'));
    const a = items[i];
    if (!a) return null;
    const b = a.getBoundingClientRect();
    return { index: i, text: a.textContent?.trim() ?? '', x: b.x + b.width / 2, y: b.y + b.height / 2 };
  });
  if (!r) return null;
  await page.mouse.move(r.x, r.y);
  await page.mouse.down();
  await page.waitForTimeout(200);
  return { index: r.index, text: r.text };
};

/* Loslassen ohne Klick: Zeiger erst aus dem Link ziehen (wie fahren.mjs), sonst navigiert react-router. */
const loslassen = async (page) => {
  await page.mouse.move(1, 1);
  await page.mouse.up();
  await page.waitForTimeout(400);
};

const pfad = (page) => page.evaluate(() => location.pathname);

/* Erst Bilder machen, wenn die App wirklich steht. Die ersten Bilder waren ganz weiss:
   Bild vor dem Laden oder Ladefehler. Hier bis 15 s auf .bottom-nav warten und sonst
   den Grund (Pfad, leeres #root, Text am Anfang) in nav-messung.json schreiben. */
export default async (page) => {
  let zustand = null;
  for (let i = 0; i < 60; i += 1) {
    zustand = await page.evaluate(() => ({
      nav: !!document.querySelector('.bottom-nav'),
      pfad: location.pathname,
      rootLeer: !document.getElementById('root')?.children.length,
      // Boot text from index.html still there = JS bundle never rendered (white = nothing served at all).
      jsNichtGestartet: !!document.querySelector('#root > .boot-fallback'),
      hintergrund: getComputedStyle(document.body).backgroundColor,
      text: (document.body.innerText || '').trim().slice(0, 160),
    }));
    if (zustand.nav) break;
    await page.waitForTimeout(250);
  }
  if (!zustand?.nav) {
    fs.appendFileSync(MESSDATEI, JSON.stringify({ variante: 'laden', fehler: 'keine .bottom-nav nach 15 s', ...zustand }) + '\n');
    console.error(`NAV FEHLER: keine .bottom-nav nach 15 s (${JSON.stringify(zustand)})`);
    return;
  }
  // Fonts und erste Übergänge abwarten, damit das Bild den Ruhezustand zeigt.
  await page.evaluate(() => document.fonts?.ready);
  await page.waitForTimeout(400);
};

/* Druck bei «weniger Bewegung» ohne Maus: data-reduced-motion am Root und data-pressed
   auf dem aktiven UND dem ersten nicht aktiven Reiter. So zeigt ein Bild beide Fälle. */
const ruhigDruck = async (page) => {
  const r = await page.evaluate(() => {
    document.documentElement.setAttribute('data-reduced-motion', 'true');
    const items = [...document.querySelectorAll('.bottom-nav__item')];
    const aktiv = items.findIndex((a) => a.getAttribute('aria-current') === 'page');
    const frei = items.findIndex((a) => a.getAttribute('aria-current') !== 'page');
    for (const i of [aktiv, frei]) if (i >= 0) items[i].setAttribute('data-pressed', 'true');
    return { aktiv, frei };
  });
  await page.waitForTimeout(200);
  return r;
};

/* Zustand am Seitenende: erst scrollen, Kompakt-Übergang abwarten, DANN Nav und letzten Inhalt messen.
   Sonst stammen navOben und «verdeckt» aus dem Zustand vor dem Scrollen (76 statt 60 px). */
const missUnten = async (page, platzhalter) => {
  await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
  await page.waitForTimeout(500);
  return page.evaluate((ph) => {
    const nav = document.querySelector('.bottom-nav');
    if (!nav) return null;
    const nb = nav.getBoundingClientRect();
    const letzter = [...document.querySelectorAll('.app-shell__content > *')]
      .filter((el) => el.id !== 'nav-pruefung-platzhalter')
      .pop();
    const lb = letzter?.getBoundingClientRect();
    const verwertbar = ph !== 'body' && !!lb;
    // FAB (QuickLogButton, .fab) sits 24 px above the nav. The last content line is only
    // safe when it ends above the FAB's top edge OR lies fully left of the FAB.
    const fab = document.querySelector('.fab');
    const fb = fab && getComputedStyle(fab).visibility !== 'hidden' ? fab.getBoundingClientRect() : null;
    const fabUeberlappt = verwertbar && fb
      ? Math.round(lb.bottom) > Math.round(fb.top) && Math.round(lb.right) > Math.round(fb.left)
      : null;
    return {
      dockStateUnten: nav.getAttribute('data-dock-state'),
      navHoeheUnten: Math.round(nb.height),
      navOben: Math.round(nb.top),
      letzterInhaltUnten: lb ? Math.round(lb.bottom) : null,
      letzterInhaltVerdeckt: verwertbar ? Math.round(lb.bottom) > Math.round(nb.top) : null,
      luftZurNav: verwertbar ? Math.round(nb.top - lb.bottom) : null,
      fab: fb
        ? {
            oben: Math.round(fb.top),
            links: Math.round(fb.left),
            groesse: `${Math.round(fb.width)}x${Math.round(fb.height)}`,
            luftZurNav: Math.round(nb.top - fb.bottom),
            letzterInhaltVerdeckt: fabUeberlappt,
            luftZumInhalt: verwertbar ? Math.round(fb.top - lb.bottom) : null,
          }
        : null,
    };
  }, platzhalter);
};

const miss = async (page, variante, extra) => {
  const m = await page.evaluate(() => {
    const nav = document.querySelector('.bottom-nav');
    if (!nav) return { fehler: 'keine .bottom-nav gefunden (Onboarding? Vollbild-Route?)' };
    const cs = (el) => getComputedStyle(el);
    const sel = nav.querySelector('.bottom-nav__selection');
    const items = [...nav.querySelectorAll('.bottom-nav__item')];
    const nb = nav.getBoundingClientRect();
    const sb = sel?.getBoundingClientRect();
    const breite = (text, px, gewicht, familie) => {
      const c = document.createElement('canvas').getContext('2d');
      c.font = `${gewicht} ${px}px ${familie}`;
      return Math.round(c.measureText(text).width * 10) / 10;
    };
    const labels = items.map((a) => {
      const l = a.querySelector('.bottom-nav__label');
      if (!l) return { fehler: 'kein .bottom-nav__label' };
      const s = cs(l);
      const platz = a.clientWidth - parseFloat(cs(a).paddingLeft) - parseFloat(cs(a).paddingRight);
      return {
        text: l.textContent,
        fontSize: s.fontSize,
        sichtbar: s.opacity !== '0' && l.getBoundingClientRect().height > 0,
        abgeschnitten: l.scrollWidth > l.clientWidth + 0.5,
        zeilenhoehe: Math.round(l.getBoundingClientRect().height * 10) / 10,
        platzPx: Math.round(platz * 10) / 10,
        breiteJetzt: breite(l.textContent, parseFloat(s.fontSize), s.fontWeight, s.fontFamily),
        breite12px: breite(l.textContent, 12, s.fontWeight, s.fontFamily),
        passt12px: breite(l.textContent, 12, s.fontWeight, s.fontFamily) <= platz,
        itemHoehe: Math.round(a.getBoundingClientRect().height),
        itemBreite: Math.round(a.getBoundingClientRect().width),
        transform: cs(a).transform,
        hintergrund: cs(a).backgroundColor,
        pressed: a.getAttribute('data-pressed'),
        aktiv: a.matches(':active'),
      };
    });
    return {
      pfad: location.pathname,
      theme: document.documentElement.getAttribute('data-theme'),
      dockState: nav.getAttribute('data-dock-state'),
      fenster: `${innerWidth}x${innerHeight}`,
      dock: {
        radius: cs(nav).borderRadius,
        hoehe: Math.round(nb.height),
        breite: Math.round(nb.width),
        links: Math.round(nb.left),
        rechts: Math.round(innerWidth - nb.right),
        abstandUnten: Math.round(innerHeight - nb.bottom),
        rand: cs(nav).borderTopWidth,
        innen: cs(nav).paddingTop,
      },
      selektion: sb && {
        radius: cs(sel).borderRadius,
        insetLinksZurAussenkante: Math.round((sb.left - nb.left) * 10) / 10,
        insetObenZurAussenkante: Math.round((sb.top - nb.top) * 10) / 10,
        konzentrischSoll: `${parseFloat(cs(nav).borderTopLeftRadius) - Math.round(sb.top - nb.top)}px`,
        hoehe: Math.round(sb.height),
      },
      labels,
      nichtsAusserhalb: nb.left >= 0 && nb.right <= innerWidth && nb.bottom <= innerHeight,
    };
  });
  // Seitenende getrennt und erst nach dem Kompakt-Übergang messen.
  const unten = m.fehler ? null : await missUnten(page, extra.platzhalter ?? 'keiner');
  const zeile = { variante, ruhig: RUHIG, ...extra, ...m, unten };
  fs.appendFileSync(MESSDATEI, JSON.stringify(zeile) + '\n');
  console.log(`NAV ${variante} ${m.fenster ?? ''}: ${JSON.stringify(m.dock ?? m)}`);
};

const fahre = (theme, art) => async (page) => {
  await setzeTheme(theme)(page);
  const extra = { startPfad: await pfad(page) };
  if (art === 'kompakt') extra.platzhalter = await kompakt(page);
  if (art === 'gedrueckt') extra.gedrueckt = await druecke(page);
  if (art === 'ruhig-druck') extra.ruhigDruck = await ruhigDruck(page);
  await miss(page, `${theme}-${art}`, extra);
  if (art === 'ruhig-druck') {
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.waitForTimeout(300);
    // Scrollen rendert die Nav neu (Kompakt hin und zurück), React kann data-pressed dabei zurücksetzen.
    await ruhigDruck(page);
  }
  if (art === 'gedrueckt') {
    // Messung scrollt; neben dem Link loslassen (kein Klick), Pfad prüfen, dann Druck für das Bild neu setzen.
    await page.evaluate(() => window.scrollTo(0, 0));
    await loslassen(page);
    const nachher = await pfad(page);
    const zeile = { variante: `${theme}-${art}-pfadcheck`, startPfad: extra.startPfad, pfadNachLoslassen: nachher, gleich: nachher === extra.startPfad };
    fs.appendFileSync(MESSDATEI, JSON.stringify(zeile) + '\n');
    if (!zeile.gleich) console.error(`NAV FEHLER: Loslassen hat navigiert (${extra.startPfad} -> ${nachher})`);
    await druecke(page);
  } else if (art === 'normal') {
    // Kompakt bleibt bewusst unten stehen: Das Bild soll den Kompakt-Zustand am Seitenende zeigen.
    // Messung scrollt nach unten (Dock wird kompakt); für das Bild zurück und Übergang abwarten.
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.waitForTimeout(400);
  }
};

export const varianten = {
  'hell-normal': fahre('light', 'normal'),
  'hell-kompakt': fahre('light', 'kompakt'),
  'hell-gedrueckt': fahre('light', 'gedrueckt'),
  'dunkel-normal': fahre('dark', 'normal'),
  'dunkel-kompakt': fahre('dark', 'kompakt'),
  'dunkel-gedrueckt': fahre('dark', 'gedrueckt'),
  'hell-ruhig-druck': fahre('light', 'ruhig-druck'),
  'dunkel-ruhig-druck': fahre('dark', 'ruhig-druck'),
};
