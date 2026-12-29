/* RED-UI-Sichtprüfung Bottom Nav (Design Schritt 2). Nur Test, ändert nichts in src/.
   Versioniert unter tools/, damit der Lauf nachvollziehbar ist (vorher untracked in .red-loop-anhang/).
   ESLint prüft nur **\/*.{ts,tsx}, diese Datei fällt nicht unter `npm run lint`.
   Lauf (App vorher mit `npm run build && npm run preview` starten, Port aus der Ausgabe nehmen):
     node .red-loop-anhang/skills/red-ui/scripts/fahren.mjs --url http://localhost:4173/today \
       --aus .red-loop-anhang/nav-bilder --projekt . --vorher tools/nav-pruefung.mjs \
       --fenster 320x568@2,390x844@3
   Danach dasselbe mit --ruhig (prefers-reduced-motion) und --aus .red-loop-anhang/nav-bilder-ruhig,
   und beides noch einmal mit --url http://localhost:4173/nutrition.
   Messwerte landen in <aus>/nav-messung.json (eine JSON-Zeile je Variante und Fenster). */
import fs from 'node:fs';
import path from 'node:path';

const AUS = (() => {
  const i = process.argv.indexOf('--aus');
  return i > 0 ? process.argv[i + 1] : '.red-loop-anhang/nav-bilder';
})();
const RUHIG = process.argv.includes('--ruhig');

const setzeTheme = (theme) => async (page) => {
  await page.evaluate((t) => document.documentElement.setAttribute('data-theme', t), theme);
  await page.waitForTimeout(150);
};

/* Kompakt wird echt erreicht: nach unten scrollen. Ist die Seite zu kurz,
   wird ein Abstandshalter angehängt und das in der Messung vermerkt. */
const kompakt = async (page) => {
  const mitPlatzhalter = await page.evaluate(() => {
    const kurz = document.documentElement.scrollHeight <= innerHeight + 200;
    if (kurz) {
      const d = document.createElement('div');
      d.id = 'nav-pruefung-platzhalter';
      d.style.height = '2000px';
      document.body.appendChild(d);
    }
    return kurz;
  });
  for (let y = 100; y <= 900; y += 100) {
    await page.evaluate((v) => window.scrollTo(0, v), y);
    await page.waitForTimeout(60);
  }
  await page.waitForTimeout(400);
  return mitPlatzhalter;
};

/* Gedrückt: Maus runter auf «Training», nicht loslassen, dann Bild. */
const druecke = async (page) => {
  const r = await page.evaluate(() => {
    const a = document.querySelectorAll('.bottom-nav__item')[1];
    if (!a) return null;
    const b = a.getBoundingClientRect();
    return { x: b.x + b.width / 2, y: b.y + b.height / 2 };
  });
  if (!r) return false;
  await page.mouse.move(r.x, r.y);
  await page.mouse.down();
  await page.waitForTimeout(200);
  return true;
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
    const letzter = [...document.querySelectorAll('.app-shell__content > *')].pop();
    window.scrollTo(0, document.documentElement.scrollHeight);
    const lb = letzter?.getBoundingClientRect();
    return {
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
      letzterInhaltVerdeckt: lb ? Math.round(lb.bottom) > Math.round(nb.top) : null,
      letzterInhaltUnten: lb ? Math.round(lb.bottom) : null,
      navOben: Math.round(nb.top),
    };
  });
  const zeile = { variante, ruhig: RUHIG, ...extra, ...m };
  fs.mkdirSync(AUS, { recursive: true });
  fs.appendFileSync(path.join(AUS, 'nav-messung.json'), JSON.stringify(zeile) + '\n');
  console.log(`NAV ${variante} ${m.fenster ?? ''}: ${JSON.stringify(m.dock ?? m)}`);
};

const fahre = (theme, art) => async (page) => {
  await setzeTheme(theme)(page);
  const extra = {};
  if (art === 'kompakt') extra.mitPlatzhalter = await kompakt(page);
  if (art === 'gedrueckt') extra.gedrueckt = await druecke(page);
  await miss(page, `${theme}-${art}`, extra);
  if (art === 'gedrueckt') {
    // Messung scrollt; Druck für das Bild erneut setzen.
    await page.evaluate(() => window.scrollTo(0, 0));
    await page.mouse.up();
    await page.waitForTimeout(400);
    await druecke(page);
  } else if (art === 'normal') {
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
};
