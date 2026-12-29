import math,random
ns={}; exec(open('gen.py').read().split('# A\n')[0],ns); ic=ns['ic']; I=ns['I']
I['back']='<path d="M15 5l-7 7 7 7"/>'; I['play']='<path d="M8 5l11 7-11 7z" fill="currentColor"/>'; I['bulb']='<path d="M9 18h6M10 21h4M8 14a6 6 0 1 1 8 0c-.8.8-1 1.500-1 2.500H9c0-1-.2-1.700-1-2.500z"/>'; I['dots']='<path d="M5 12h.01M12 12h.01M19 12h.01"/>'
W,S,G,V,O='#3D8BFF','#8E7CFF','#2BE24B','#FF9F43','#FF6B6B'
V='#2DD4BF'; O='#FFB02E'
random.seed(4)
def wave(w,h,y,amp,phase,n=2):
    p=' '.join(f'L{x} {y+amp*math.sin(phase+x/w*n*2*math.pi):.1f}' for x in [*range(0,w,6),w]); return f'M0 {h} {p} L{w} {h}Z'
def water(w,h,lvl,id):
    y=h*(1-lvl)
    b=''.join(f'<circle cx="{random.randint(10,w-10)}" cy="{random.randint(int(y)+14,h)}" r="{random.choice([1.5,2,3,4])}" fill="#fff" opacity="{random.choice([.12,.2,.3])}"/>' for _ in range(int(w*h*lvl/2200)))
    return f'<svg class=bg viewBox="0 0 {w} {h}" preserveAspectRatio=none><defs><linearGradient id={id} x1=0 y1=0 x2=0 y2=1><stop stop-color="#4E9BFF"/><stop offset=.35 stop-color="#1A5FE0"/><stop offset=1 stop-color="#062466"/></linearGradient></defs><path d="{wave(w,h,y-5,h*.018+2,1.9)}" fill="#7DB6FF" opacity=".35"/><path d="{wave(w,h,y,h*.02+2,.3)}" fill="url(#{id})"/>{b}</svg>'
def night(w,h,id):
    st=''.join(f'<circle cx="{random.randint(0,w)}" cy="{random.randint(0,h)}" r="{random.choice([.6,.9,1.3])}" fill="#fff" opacity="{random.choice([.3,.6,.9])}"/>' for _ in range(w*h//1100))
    return f'<svg class=bg viewBox="0 0 {w} {h}" preserveAspectRatio=none><defs><linearGradient id={id} x1=0 y1=0 x2=0 y2=1><stop stop-color="#120d33"/><stop offset=1 stop-color="#3a2c86"/></linearGradient></defs><rect width={w} height={h} fill="url(#{id})"/>{st}</svg>'
def ridge(w,h,p,id):
    pts=[(x,h*(.72-.36*math.sin(x/w*2.6)-.07*math.sin(x/w*17)-.04*math.sin(x/w*41))) for x in [*range(0,w,5),w]]
    d='M0 %d '%h+' '.join(f'L{x} {y:.1f}' for x,y in pts)+f' L{w} {h}Z'; l='M'+' L'.join(f'{x} {y:.1f}' for x,y in pts)
    e=min(pts,key=lambda q:abs(q[0]-w*p)); back='M0 %d '%h+' '.join(f'L{x} {h*(.5-.2*math.sin(x/w*4+2)-.05*math.sin(x/w*23)):.1f}' for x in [*range(0,w,5),w])+f' L{w} {h}Z'
    return f'<svg class=bg viewBox="0 0 {w} {h}" preserveAspectRatio=none><defs><linearGradient id={id} x1=0 y1=0 x2=0 y2=1><stop stop-color="{G}" stop-opacity=".55"/><stop offset=1 stop-color="{G}" stop-opacity=".04"/></linearGradient><clipPath id={id}c><rect width="{w*p}" height="{h}"/></clipPath></defs><path d="{back}" fill="#0c2411"/><path d="{d}" fill="#0d1b10"/><path d="{l}" stroke="#ffffff40" stroke-width=2 fill=none /><g clip-path="url(#{id}c)"><path d="{d}" fill="url(#{id})"/><path d="{l}" stroke="{G}" stroke-width=3.5 fill=none /></g><circle cx={e[0]} cy={e[1]} r=7 fill="#fff" stroke="{G}" stroke-width=4 /></svg>'
def ring(s,p,c,sw):
    r=s/2-sw; q=2*math.pi*r; return f'<svg width={s} height={s}><circle cx={s/2} cy={s/2} r={r} fill=none stroke="#ffffff1c" stroke-width={sw} /><circle cx={s/2} cy={s/2} r={r} fill=none stroke="{c}" stroke-width={sw} stroke-linecap=round stroke-dasharray="{q*p} {q}" transform="rotate(-90 {s/2} {s/2})"/></svg>'
st='<div class=st><b>9:41</b><i></i></div>'
def ph(c): return f'<div class=ph>{st}{c}</div>'
M='<svg viewBox="0 0 100 100" width="100%" height="100%" style="display:block;border-radius:50%;filter:blur(.6px)"><g fill="#6f659c" opacity=".33"><ellipse cx=36 cy=30 rx=17 ry=12 /><ellipse cx=60 cy=40 rx=13 ry=10 /><ellipse cx=30 cy=56 rx=11 ry=14 /><ellipse cx=70 cy=62 rx=7 ry=8 /><circle cx=50 cy=78 r=5 /><circle cx=78 cy=34 r=4 /></g><g fill="#fff" opacity=".5"><circle cx=52 cy=80 r=2.5 /><circle cx=44 cy=58 r=2 /><circle cx=68 cy=22 r=2 /></g></svg>'
# overview
def band(bg,n,s,btn,c,done=0): 
    return f'<div class=band>{bg}<div class=bt><b>{n}</b><span>{s}</span></div><div class=btn style="{"background:"+c+";color:#050a06" if not done else "background:#ffffff26;color:#fff"}">{btn}</div></div>'
sug=''.join(f'<u style="background:{O if x else "#ffffff1c"}"></u>' for x in [1,1,1,1,1,0,1,1,0,1,1,1,1,1])
str_=f'<div class=bg style="background:linear-gradient(100deg,#06201d,#0b3b36)"></div><div class=mini>{ring(66,.67,V,6)}</div>'
A=f'<div class=hd><div><h1>Gewohnheiten</h1><p class=sub>3 von 5 heute geschafft</p></div><span class="gl rd">{ic("plus",22,G)}</span></div><div class=bands>'
A+=band(water(353,104,.42,'w1'),'Wasser','1,0 von 2,5 l','+ 2,5 dl',W)+band(night(353,104,'n1')+f'<div class=moon>{M}</div>','Schlaf','7 h 15 · aus Health',ic('check',24,'#fff',3),S,1)
A+=band(ridge(353,104,.99,'r1'),'Schritte','8’240 · aus Health',ic('check',24,'#fff',3),G,1)+band(str_,'Dehnen','6 von 10 min',ic('play',20)+' Start',V)
A+=band(f'<div class=bg style="background:linear-gradient(100deg,#2a1a04,#4d3108)"></div><div class=sdots>{sug}</div>','Zuckerfrei','5 Tage in Folge',ic('check',24,'#fff',3),O,1)
A+='</div>'
def det(c,name,hero,big,sub,chart,title,ins,act,tabs=1):
    t=''.join(f'<span class="{"a" if i==tabs else ""}">{x}</span>' for i,x in enumerate(['Tag','Woche','Monat']))
    return f'<div class=hero>{hero}<div class=shade></div></div><div class="hd z"><span class="gl rd">{ic("back",22,"#fff")}</span><b class=nm>{name}</b><span class="gl rd">{ic("dots",22,"#fff",3)}</span></div><div class=big><strong>{big}</strong><span>{sub}</span></div><div class="gl tabs">{t}</div><div class=ct><b>{title}</b></div><div class=chart>{chart}</div><div class=ins style="--c:{c}">{ic("bulb",24,c)}<p>{ins}</p></div><div class=act>{act}</div>'
def bars(v,l,c,goal=None,lab=None,hi=None,w=345,h=116):
    n=len(v); g=w/n; bw=min(26,g*.62); o=f'<svg width={w} height={h+22}>'
    if goal: o+=f'<line x1=0 x2={w} y1={h-h*goal} y2={h-h*goal} stroke="#ffffff66" stroke-dasharray="3 5" stroke-width=1.5 />'
    for i,x in enumerate(v):
        hh=max(4,h*x); o+=f'<rect x={i*g+(g-bw)/2} y={h-hh} width={bw} height={hh} rx={min(8,bw/2)} fill="{c}" opacity="{1 if (goal is None or x>=goal) else .42}"/>'
        if l[i]: o+=f'<text x={i*g+g/2} y={h+18} text-anchor=middle fill="{"#fff" if i==hi else "#b9c4ba"}" font-size=13 font-weight="{700 if i==hi else 400}">{l[i]}</text>'
    return o+'</svg>'
D=['Mo','Di','Mi','Do','Fr','Sa','So']
btn=lambda t,c:f'<div class=pb style="background:{c}">{t}</div>'
B=det(W,'Wasser',water(393,390,.42,'w2'),'1,0 l','Noch 1,5 l bis zum Ziel',bars([.2,.5,.5,0,.8,.2,0,0,.3,.6,.95,.4],['8','','10','','12','','14','','16','','18',''],W),'Wann du trinkst','Zwischen 13 und 16 Uhr trinkst du fast nichts. <b>Ein Glas um 14 Uhr</b> bringt dich ans Ziel.',''.join(btn(x,W) for x in ['2 dl','3 dl','5 dl'])+'<div class="pb gl" style="color:#fff">Andere</div>',0)
# sleep chart
o='<svg width=345 height=138>'
for i,(a,b) in enumerate([(23.1,6.2),(22.8,6.3),(23.4,6.1),(23,6.4),(24.3,8.2),(24.6,8.6),(23.1,6.35)]):
    y=lambda t:(t-22)/11*112; x=i*49.3+13; o+=f'<rect x={x} y={y(a)} width=22 height={y(b+24)-y(a)} rx=11 fill="{S}" opacity="{1 if i==6 else .6}"/><text x={x+11} y=134 text-anchor=middle fill="{"#fff" if i==6 else "#b9c4ba"}" font-size=13 font-weight="{700 if i==6 else 400}">{D[i]}</text>'
o+='</svg>'
C=det(S,'Schlaf',night(393,390,'n2')+'<div class="moon bigm">'+M+'</div>','7 h 15','23:06 bis 06:21 · Ziel 7 h',o,'Wann du schläfst','Am Wochenende gehst du <b>1 h 20 später</b> ins Bett. Danach schläfst du am Montag schlechter ein.',f'<div class="auto gl">{ic("check",20,S,3)} Kommt von selbst aus Apple Health</div>')
E_=det(G,'Schritte',ridge(393,390,.9,'r2'),'8’240','Ziel 8’000 geschafft',bars([.62,.95,.7,.5,.8,.38,.73],D,G,.7,hi=6),'Deine Woche','Dienstag ist dein stärkster Tag. <b>Am Samstag</b> fehlen dir im Schnitt 3’600 Schritte.',f'<div class="auto gl">{ic("check",20,G,3)} Kommt von selbst aus Apple Health</div>')
F=det(V,'Dehnen',f'<div class=bg style="background:radial-gradient(circle at 50% 46%,#0f5a52,#04110f 70%)"></div><div class=bigr>{ring(250,.67,V,14)}<div><strong>3:20</strong><span>noch übrig</span></div></div>','','',bars([.5,.9,0,.6,.75,.3,.4],D,V,.6,hi=6),'Minuten pro Tag','Nach dem Training dehnst du doppelt so oft. <b>Hänge es direkt ans Training.</b>',btn(ic('play',20)+' Weiter',V))
cal=''.join(f'<u class="{"y" if x==1 else "n" if x==0 else "f"} {"t" if i==27 else ""}">{i+1}</u>' for i,x in enumerate([1,1,0,1,1,1,0,1,1,1,1,1,0,1,1,1,1,1,1,0,1,1,0,1,1,1,1,1,2,2,2]))
H=det(O,'Zuckerfrei',f'<div class=bg style="background:radial-gradient(circle at 50% 100%,#6b430a,#120b02 75%)"></div><div class=cal>{"".join(f"<em>{x}</em>" for x in D)}<s></s>{cal}</div>','','',bars([.9,.85,.95,.9,.7,.35,.5],D,O,hi=None),'An welchen Tagen es klappt','Samstag ist dein schwacher Tag. <b>Beste Serie: 6 Tage.</b> Noch zwei Tage, dann ist sie geschlagen.',f'<div class="auto gl">{ic("check",20,O,3)} Heute geschafft</div>',2)
css=open('gen.py').read().split("css='''")[1].split("'''")[0]+'''.ph{isolation:isolate;clip-path:inset(0 round 54px);background:#020A03}.st{position:relative;z-index:9}.sub{color:#c3cdc4;font-size:16px;margin-top:2px}.z{z-index:9;padding-top:16px}.nm{font-size:19px}
.bg{position:absolute;inset:0;width:100%;height:100%}.bands{position:absolute;top:140px;left:20px;right:20px;display:grid;gap:12px}.band{height:113px;border-radius:30px;position:relative;overflow:hidden;background:#0a130c;box-shadow:inset 0 0 0 1px #ffffff1c,0 14px 26px #000a}
.band:after{content:"";position:absolute;inset:0;border-radius:30px;box-shadow:inset 0 1px 0 #ffffff3d;background:linear-gradient(90deg,#000000a6,transparent 60%)}.bt{position:absolute;left:20px;top:50%;transform:translateY(-50%);z-index:3;text-shadow:0 1px 6px #000}.bt b{font-size:22px;display:block}.bt span{font-size:15px;color:#e6ece7}
.btn{position:absolute;right:16px;top:50%;transform:translateY(-50%);z-index:3;min-width:52px;height:52px;border-radius:26px;display:flex;gap:6px;align-items:center;justify-content:center;font-weight:700;font-size:16px;padding:0 14px}
.moon{position:absolute;right:92px;top:18px;width:46px;height:46px;border-radius:50%;background:radial-gradient(circle at 36% 32%,#fff,#d9d4ee 50%,#6c6299 95%);box-shadow:0 0 34px #b8aaff99}.bigm{width:112px;height:112px;right:42px;top:122px;box-shadow:0 0 80px #b8aaff99}
.mini{position:absolute;right:134px;top:23px}.sdots{position:absolute;right:84px;top:34px;display:grid;grid-template-columns:repeat(7,13px);gap:7px 5px}.sdots u{width:13px;height:13px;background:none;border-radius:50%}
.hero{position:absolute;top:0;left:0;right:0;height:390px}.shade{position:absolute;inset:0;background:linear-gradient(#020A0399,transparent 30%,transparent 74%,#020A03)}.big{position:absolute;top:262px;left:24px;z-index:5;text-shadow:0 2px 14px #000c}.big strong{font-size:62px;letter-spacing:-2px;line-height:1;display:block}.big span{font-size:16px;color:#eef3ef}
.tabs{position:absolute;top:366px;left:20px;right:20px;height:44px;border-radius:22px;display:flex;padding:4px;z-index:6;background:#142017}.tabs span{flex:1;text-align:center;line-height:36px;font-size:15px;font-weight:600;border-radius:18px;color:#c9d3ca}.tabs .a{background:#ffffff2b;color:#fff}
.ct{position:absolute;top:428px;left:24px;font-size:17px}.chart{position:absolute;top:462px;left:24px}.ins{position:absolute;top:614px;left:24px;right:24px;display:flex;gap:12px;align-items:flex-start}.ins svg{flex:none;margin-top:1px}.ins p{font-size:15.5px;line-height:1.38;color:#dbe3dc}.ins b{color:#fff}
.act{position:absolute;bottom:26px;left:20px;right:20px;display:flex;gap:9px}.pb{flex:1;height:56px;border-radius:28px;display:flex;align-items:center;justify-content:center;gap:8px;font-weight:700;font-size:17px;color:#050a06}.auto{flex:1;height:52px;border-radius:26px;display:flex;align-items:center;justify-content:center;gap:9px;font-size:15px;color:#dbe3dc}
.bigr{position:absolute;left:0;right:0;top:108px;display:grid;place-items:center}.bigr>*{grid-area:1/1}.bigr div{text-align:center}.bigr strong{font-size:62px;letter-spacing:-2px;display:block;line-height:1}.bigr span{color:#d5ddd6;font-size:16px}
.cal{position:absolute;top:116px;left:24px;right:24px;display:grid;grid-template-columns:repeat(7,1fr);gap:5px 0;justify-items:center}.cal em{font-style:normal;font-size:13px;color:#d9cfbd}.cal s{display:none}.cal u{width:38px;height:38px;border-radius:50%;font-size:14px;font-weight:600;background:none}.cal .y{background:#FFB02E;color:#1c1102}.cal .n{background:#ffffff1c}.cal .f{box-shadow:inset 0 0 0 1px #ffffff33;color:#d9cfbd}.cal .t{box-shadow:0 0 0 3px #fff}'''
def page(f,l):
    o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
    for t,p,b in l: o+=f'<div class=col><h2>{t}</h2><p>{p}</p>{ph(b)}</div>'
    open(f,'w').write(o+'</div>')
page('g1.html',[('1 · Übersicht','Alles eintragen, je ein Tipp.',A),('2 · Wasser','Füllt sich, zeigt deine Uhrzeiten.',B),('3 · Schlaf','Nacht mit Einschlaf- und Weckzeit.',C)])
page('g2.html',[('4 · Schritte','Dein Tag als Berg.',E_),('5 · Dehnen','Mit Timer.',F),('6 · Zuckerfrei','Ja oder nein, als Monat.',H)])
