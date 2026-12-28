#!/usr/bin/env python3
"""Builds food.sqlite, the food list the iPhone app searches and scans without a network.

usage: build-food-db.py <Schweizer_Naehrwertdatenbank.xlsx> <products.tsv> <food.sqlite>
products.tsv comes from filter-openfoodfacts.py. Sources and licences: docs/FOOD-DATA.md.
"""
import csv, math, os, re, sqlite3, sys, xml.etree.ElementTree as ET, zipfile

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'

def sheets(path):
    z = zipfile.ZipFile(path)
    shared = [''.join(t.text or '' for t in s.iter(NS + 't')) for s in ET.fromstring(z.read('xl/sharedStrings.xml'))]
    for i in (1, 2):  # generic foods, brand products
        rows = []
        for r in ET.fromstring(z.read(f'xl/worksheets/sheet{i}.xml')).iter(NS + 'row'):
            row = {}
            for c in r:
                v = c.find(NS + 'v')
                if v is not None:
                    row[re.match('[A-Z]+', c.get('r'))[0]] = shared[int(v.text)] if c.get('t') == 's' else v.text
            rows.append(row)
        yield rows

def value(text):
    """The number, 0 for traces; None when it is missing or not a sensible amount."""
    text = (text or '').strip().replace(',', '.')
    if text.lower() in ('sp.', 'tr.', 'spuren'): return 0.0
    try: n = float(text.lstrip('<'))
    except ValueError: return None
    return round(n, 1) if math.isfinite(n) and n >= 0 else None

def plausible(kcal, p, c, f):
    if None in (kcal, p, c, f) or kcal > 950 or max(p, c, f) > 100 or p + c + f > 105: return False
    # Fibre, alcohol and sugar substitutes explain a gap, but not one as wide as kJ typed as kcal.
    return abs(kcal - (4 * p + 4 * c + 9 * f)) <= max(80, kcal * 0.45)

def clean(text): return re.sub(r'\s+', ' ', text or '').strip()

def gtin_ok(code):
    d = [int(x) for x in code.zfill(14)]
    return (10 - sum(x * (3 if i % 2 == 0 else 1) for i, x in enumerate(d[:13])) % 10) % 10 == d[13]

def main(xlsx, tsv, out):
    if os.path.exists(out): os.remove(out)
    db = sqlite3.connect(out)
    db.executescript('''PRAGMA page_size=4096;
      CREATE TABLE food(id INTEGER PRIMARY KEY, code INTEGER, name TEXT NOT NULL, extra TEXT, kcal REAL NOT NULL, protein REAL NOT NULL, carbs REAL NOT NULL, fat REAL NOT NULL, rank INTEGER NOT NULL,
        sugar REAL, fibre REAL, saturated REAL, salt REAL);''')
    basics = 0
    for rows in sheets(xlsx):
        head = next(r for r in rows if 'Name' in r.values())
        col = {v: k for k, v in head.items()}
        for r in rows[rows.index(head) + 1:]:
            get = lambda k: r.get(col[k])
            n = [value(get(k)) for k in ('Energie, Kilokalorien (kcal)', 'Protein (g)', 'Kohlenhydrate, verfügbar (g)', 'Fett, total (g)')]
            name, unit = clean(get('Name')), clean(get('Bezugseinheit'))
            if not name or None in n: continue
            more = [value(get(k)) for k in ('Zucker (g)', 'Nahrungsfasern (g)', 'Fettsäuren, gesättigt (g)', 'Salz (NaCl) (g)')]
            if '100ml' in unit.replace(' ', ''):  # the app counts per 100 g
                density = value(get('Dichte'))
                if not density: continue
                n = [round(x / density, 1) for x in n]
                more = [None if x is None else round(x / density, 1) for x in more]
            db.execute('INSERT INTO food(name,extra,kcal,protein,carbs,fat,rank,sugar,fibre,saturated,salt) VALUES(?,?,?,?,?,?,?,?,?,?,?)', (name[:120], clean(get('Synonyme')) or None, *n, 1000000 - len(name), *more))
            basics += 1
    seen, kept, dropped = set(), 0, 0
    for r in csv.reader(open(tsv, encoding='utf8'), delimiter='\t', quoting=csv.QUOTE_NONE):
        code, name, brand, _, swiss, *n, scans = r[:10]; more = [value(x) for x in r[10:]]
        # Nobody can eat more sugar than carbohydrate: such a value is a typing mistake, so it counts as unknown.
        if value(n[2]) is not None: more = [m if m is not None and m <= top + 0.5 else None for m, top in zip(more, (value(n[2]), 100, value(n[3]) or 0, 100))]
        scans = int(float(scans)); n = [value(x) for x in n]
        if swiss == '0' and scans <= 2: continue
        # 13 digits from 2 on are a shop's own scale label: next door the same number is something else.
        if len(code) == 13 and code[0] == '2': dropped += 1; continue
        if code.lstrip('0') in seen or not gtin_ok(code) or not plausible(*n) or len(clean(name)) < 2: dropped += 1; continue
        seen.add(code.lstrip('0')); brand = clean(brand.split(',')[0])[:40]
        db.execute('INSERT INTO food(code,name,extra,kcal,protein,carbs,fat,rank,sugar,fibre,saturated,salt) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)', (int(code), clean(name)[:120], brand or None, *n, scans + (50 if swiss == '1' else 0), *more))
        kept += 1
    db.executescript('''CREATE INDEX food_code ON food(code) WHERE code IS NOT NULL;
      CREATE VIRTUAL TABLE words USING fts5(name, extra, content='food', content_rowid='id', tokenize='unicode61 remove_diacritics 2', prefix='2 3', detail=none);
      INSERT INTO words(words) VALUES('rebuild'); INSERT INTO words(words) VALUES('optimize');''')
    db.commit(); db.execute('VACUUM'); db.close()
    print(f'basics {basics}, products {kept}, dropped {dropped}, {os.path.getsize(out) / 1e6:.1f} MB')

if __name__ == '__main__': main(*sys.argv[1:4])
