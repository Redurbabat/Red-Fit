I={'sleep':'<path d="M20 14.5A8.5 8.5 0 0 1 9.5 4 8.5 8.5 0 1 0 20 14.5z"/>','water':'<path d="M12 3s6.5 7 6.5 11.5a6.5 6.5 0 0 1-13 0C5.5 10 12 3 12 3z"/>','steps':'<path d="M13 4.5h.01M9 21l2-6 3 2v4M7 12l2-4 4-1 2 4 3 1M11 15l1.5-6"/>','stretch':'<path d="M12 4.5h.01M4 9c5 2 11 2 16 0M12 10v5M12 15l-5 5M12 15l5 5"/>','sugar':'<path d="M5 19C5 9 10 5 19 5c0 9-4 14-14 14zM5 19l7-7"/>','check':'<path d="M5 12.5l4.5 4.5L19 7.5"/>','plus':'<path d="M12 5v14M5 12h14"/>','flame':'<path d="M12 3c1 4 6 6 6 11a6 6 0 0 1-12 0c0-3 2-4 2.500-6.500C10 9 11 9 12 3z"/>'}
def ic(n,s=22,c='currentColor',w=2): return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round">{I[n]}</svg>'
H=[('sleep','Schlaf','7 h 15 von 7 h',1),('water','Wasser','1,0 von 2,5 l',.4),('steps','Schritte','8’240 von 8’000',1),('stretch','Dehnen','10 Minuten',1),('sugar','Zuckerfrei','Heute noch offen',0)]
top=lambda t:f'<div class=st><b>9:41</b><i></i></div><div class=hd><h1>{t}</h1><span class="gl rd">{ic("plus",22,"#2BE24B")}</span></div>'
# A
def ring(p,s=62):
    r=s/2-3; c=2*3.14159*r
    return f'<svg class=rg width={s} height={s}><circle cx={s/2} cy={s/2} r={r} fill=none stroke="#ffffff1f" stroke-width=4 /><circle cx={s/2} cy={s/2} r={r} fill=none stroke="#2BE24B" stroke-width=4 stroke-linecap={"round" if p else "butt"} stroke-dasharray="{c*p} {c}" transform="rotate(-90 {s/2} {s/2})"/></svg>'
pos=[(20,470),(110,535),(166+0,560)]
A=top('Heute')+'''<div class=aw><div class=aglow></div><img class=dim src=portrait.png><img class=lit src=portrait.png></div>
<div class=abig><b>3 von 5</b><span>Noch zwei, dann ist er ganz wach.</span></div><div class=arow>'''
for k,n,s,p in H:
    A+=f'<div class=orb><div class="gl o {"on" if p>=1 else ""}">{ring(p)}{ic(k,26,"#2BE24B" if p>=1 else "#fff")}</div><b>{n}</b></div>'
A+=f'</div><div class="gl abar">{ic("water",22,"#2BE24B")}<div><b>Wasser</b><span>1,0 von 2,5 l</span></div><em>+ 2,5 dl</em></div>'
# B
B=top('Heute')+f'''<div class=stage><div class="card l"><img src=sleep.png></div><div class="card r"><img src=steps.png></div>
<div class="card m"><div class=fill></div><img src=water.png><div class=cap><b>Wasser</b><strong>1,0 <small>von 2,5 l</small></strong></div></div></div>
<div class=hold><div class="gl hb">+ 2,5 dl</div><span>Gedrückt halten für eine andere Menge</span></div><div class=strip>'''
for i,(k,n,s,p) in enumerate(H):
    B+=f'<div class="gl sm {"on" if p>=1 else ""} {"cur" if i==1 else ""}">{ic("check" if p>=1 else k,22,"#2BE24B" if p>=1 else "#fff",2.6 if p>=1 else 2)}</div>'
B+='</div><div class=bcap>3 von 5 geschafft</div>'
# C
days=['Mo','Di','Mi','Do','Fr','Sa','So']
W=['1111110','1101100','1110111','0111111','1011000'];today=5
C=top('Gewohnheiten')+'''<div class=fire><div class=fglow></div><img src=streak.png><div class=ft><strong>12</strong><b>Tage Feuer</b><span>Jede Gewohnheit legt Holz nach.</span></div></div><div class=tbl><div class="r h"><span></span>'''
C+=''.join(f'<i class="{"now" if d==today else ""}">{x}</i>' for d,x in enumerate(days))+'</div>'
for (k,n,s,p),w in zip(H,W):
    C+=f'<div class=r><span>{ic(k,20,"#2BE24B" if p>=1 else "#fff")}<b>{n}</b></span>'
    for d in range(7):
        on = (p>=1) if d==today else (w[d]=='1' and d<today)
        C+=f'<i><u class="{"on" if on else ""} {"now" if d==today else ""} {"fut" if d>today else ""}">{ic("check",15,"#00140A",3.4) if on else ""}</u></i>'
    C+='</div>'
C+='</div><div class=cnote>Schlaf, Wasser und Schritte hakt die App selbst ab.</div>'
css='''*{box-sizing:border-box;margin:0}body{background:#0c0d0c;color:#fff;font-family:-apple-system,system-ui;width:1380px;padding:34px 40px}
.all{display:flex;gap:44px;justify-content:center}.col>h2{font-size:27px;margin-bottom:4px}.col>p{color:#b9c4ba;font-size:17px;margin-bottom:18px}
.ph{width:393px;height:800px;border-radius:54px;background:radial-gradient(120% 60% at 50% 0,#06180a,#020A03 60%);position:relative;overflow:hidden;box-shadow:0 0 0 2px #3a3d3a,0 0 0 9px #000,0 30px 60px #000}
.st{display:flex;padding:18px 34px 0;font-size:16px;align-items:center}.st i{position:absolute;left:50%;top:12px;margin-left:-58px;width:116px;height:33px;border-radius:20px;background:#000}
.hd{display:flex;justify-content:space-between;align-items:center;padding:24px 22px 0;position:relative;z-index:5}h1{font-size:33px;letter-spacing:-.6px}
.gl{background:linear-gradient(160deg,#ffffff24,#ffffff0a 55%,#ffffff14);box-shadow:inset 0 1px 0 #ffffff40,inset 0 0 0 .7px #ffffff26,0 10px 24px #0009}.rd{width:46px;height:46px;border-radius:50%;display:grid;place-items:center}
.aw{position:absolute;left:0;right:0;top:96px;height:430px;display:grid;place-items:center}.aw img{grid-area:1/1;height:440px}.dim{filter:brightness(.3)}
.lit{-webkit-mask:linear-gradient(0deg,#000 52%,transparent 68%);filter:brightness(1.12)}.aglow{grid-area:1/1;width:340px;height:300px;margin-top:150px;background:radial-gradient(closest-side,#2be24b55,transparent)}
.abig{position:absolute;top:510px;left:0;right:0;text-align:center}.abig b{font-size:34px;display:block}.abig span{color:#b9c4ba;font-size:16px}
.arow{position:absolute;top:594px;left:12px;right:12px;display:flex;justify-content:space-between}.orb{width:73px;text-align:center}.orb b{font-size:13px;font-weight:600;display:block;margin-top:7px;white-space:nowrap}
.o{width:62px;height:62px;border-radius:50%;display:grid;place-items:center;margin:auto;position:relative}.o>*{grid-area:1/1}.o.on{background:radial-gradient(circle at 50% 30%,#2be24b4d,#2be24b12)}
.abar{position:absolute;left:18px;right:18px;bottom:28px;height:66px;border-radius:33px;display:flex;align-items:center;gap:13px;padding:0 10px 0 20px}.abar div{flex:1}.abar span{display:block;color:#b9c4ba;font-size:14px}.abar em{font-style:normal;font-weight:700;background:#2BE24B;color:#00140A;height:46px;border-radius:23px;padding:0 20px;line-height:46px}
.stage{position:absolute;top:120px;left:0;right:0;height:430px;perspective:900px}.card{position:absolute;overflow:hidden;border-radius:34px;background:#071309;box-shadow:inset 0 0 0 1px #ffffff1f,0 30px 50px #000c}
.card img{position:absolute;left:50%;transform:translateX(-50%)}.m{left:56px;width:281px;height:420px;z-index:3}.m img{height:370px;top:-6px}.l,.r.card{}
.card.l,.card.r{width:240px;height:350px;top:34px;filter:brightness(.55)}.card.l{left:-120px;transform:rotateY(38deg)}.card.r{right:-120px;transform:rotateY(-38deg)}.card.l img,.card.r img{height:350px}
.fill{position:absolute;left:0;right:0;bottom:0;height:40%;background:linear-gradient(#2be24b66,#2be24b1f);border-top:2px solid #2BE24B}.cap{position:absolute;left:0;right:0;bottom:0;padding:46px 22px 20px;background:linear-gradient(transparent,#020a03e6 45%)}.cap b{font-size:18px}.cap strong{display:block;font-size:40px;letter-spacing:-1px}.cap small{font-size:18px;color:#c9d3ca;letter-spacing:0;font-weight:600}
.hold{position:absolute;top:562px;left:0;right:0;text-align:center}.hb{display:inline-block;background:#2BE24B;color:#00140A;font-weight:700;font-size:18px;padding:15px 48px;border-radius:28px}.hold span{display:block;margin-top:11px;color:#b9c4ba;font-size:14px}
.strip{position:absolute;top:672px;left:0;right:0;display:flex;gap:13px;justify-content:center}.sm{width:50px;height:50px;border-radius:50%;display:grid;place-items:center}.sm.on{background:#2be24b2e}.sm.cur{box-shadow:0 0 0 2.5px #fff}.bcap{position:absolute;bottom:34px;left:0;right:0;text-align:center;font-weight:600}
.fire{position:absolute;top:104px;left:0;right:0;height:320px}.fire img{position:absolute;height:330px;left:112px;top:0}.fglow{position:absolute;right:-30px;bottom:-20px;width:300px;height:280px;background:radial-gradient(closest-side,#2be24b4d,transparent)}
.ft{position:absolute;left:22px;top:34px;width:130px}.ft strong{font-size:74px;line-height:.95;display:block;letter-spacing:-3px}.ft b{font-size:18px}.ft span{display:block;color:#c3cdc4;font-size:14px;margin-top:6px;line-height:1.35;width:104px}
.tbl{position:absolute;top:436px;left:20px;right:14px}.tbl .r{display:flex;align-items:center;height:50px;border-bottom:1px solid #ffffff14}.tbl .h{height:30px;border:0}.tbl span{width:141px;display:flex;gap:9px;align-items:center;font-size:15px;white-space:nowrap}.tbl i{flex:1;font-style:normal;font-size:13px;color:#b9c4ba;display:grid;place-items:center}.tbl i.now{color:#2BE24B;font-weight:700}
u{width:25px;height:25px;border-radius:50%;background:#ffffff17;display:grid;place-items:center;text-decoration:none}u.on{background:#1c9a35}u.now{width:29px;height:29px;box-shadow:0 0 0 2px #2BE24B}u.now.on{background:#2BE24B}u.fut{background:none;box-shadow:inset 0 0 0 1px #ffffff1f}
.cnote{position:absolute;bottom:32px;left:22px;right:22px;color:#b9c4ba;font-size:14px;text-align:center}'''
o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
for t,p,b in [('A · Er wacht auf','Mit jeder Gewohnheit kommt mehr Licht.',A),('B · Szenen','Jede Gewohnheit hat ihr eigenes Bild.',B),('C · Lagerfeuer','Die ganze Woche auf einen Blick.',C)]: o+=f'<div class=col><h2>{t}</h2><p>{p}</p><div class=ph>{b}</div></div>'
open('v.html','w').write(o+'</div>')
