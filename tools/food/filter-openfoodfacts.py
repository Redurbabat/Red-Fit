# off.py: reads the Open Food Facts export from stdin and keeps products sold in CH/DE/AT/LI with all four values
import sys,re
X='/private/tmp/claude-502/s/074165166854/scratchpad/daten/off.tsv'
f=sys.stdin.buffer; head=f.readline().decode().rstrip('\n').split('\t')
C={k:head.index(k) for k in ('code','product_name','brands','quantity','countries_tags','energy-kcal_100g','proteins_100g','carbohydrates_100g','fat_100g','unique_scans_n')}
want=(b'en:switzerland',b'en:germany',b'en:austria',b'en:liechtenstein'); n=k=0
with open(X,'w') as out:
    for line in f:
        n+=1
        if not any(w in line for w in want): continue
        p=line.rstrip(b'\n').split(b'\t')
        if len(p)!=len(head): continue
        g=lambda c:p[C[c]].decode('utf8','replace').strip()
        t=g('countries_tags')
        if not all(g(c) for c in ('code','product_name','energy-kcal_100g','proteins_100g','carbohydrates_100g','fat_100g')): continue
        if not re.fullmatch(r'\d{7,14}',g('code')): continue
        k+=1; out.write('\t'.join([g('code'),g('product_name'),g('brands'),g('quantity'),'1' if 'en:switzerland' in t else '0']+[g(c) for c in ('energy-kcal_100g','proteins_100g','carbohydrates_100g','fat_100g')]+[g('unique_scans_n') or '0'])+'\n')
print('lines',n,'kept',k)
