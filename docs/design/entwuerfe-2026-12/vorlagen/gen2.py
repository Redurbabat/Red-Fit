src=open('gen.py').read(); ns={}; exec(src.split('# A\n')[0],ns); ic=ns['ic']
I=ns['I']; I['train']='<path d="M3 9v6M6.500 6.500v11M17.500 6.500v11M21 9v6M6.500 12h11"/>'; I['top']='<path d="M3 20l7-13 4 6 2-3 5 10z"/>'
css=src.split("css='''")[1].split("'''")[0]
G='#2BE24B'
hd=lambda t,s:f'<div class=st><b>9:41</b><i></i></div><div class="hd z"><div><h1>{t}</h1><p class=sub>{s}</p></div><span class="gl rd">{ic("plus",22,G)}</span></div>'
def tag(x,y,k,n,s,on,right=False):
    c=f'<div class="dot {"on" if on else ""}">{ic("check" if on else k,20,"#00140A" if on else "#fff",3 if on else 2)}</div>'
    t=f'<div class=tx><b>{n}</b><span>{s}</span></div>'
    return f'<div class="gl tg {"rt" if right else ""}" style="top:{y}px;{"right" if right else "left"}:{x}px">{c}{t}</div>'
# D rock
D='<img class=rock2 src=goal.png><img class=rock src=goal.png><div class=mist></div>'+hd('Dein Fels','Noch 2 Griffe bis oben')
D+=tag(18,612,'sleep','Schlaf','7 h 15',1)+tag(16,522,'steps','Schritte','8’240',1,True)+tag(14,428,'train','Training','48 min',1)
D+=tag(16,176,'water','Wasser','1,0 von 2,5 l',0,True)+tag(14,232,'sugar','Zuckerfrei','offen',0)
D+=f'<div class="gl abar">{ic("water",22,G)}<div><b>Nächster Griff: Wasser</b><span>Noch 1,5 l</span></div><em>+ 2,5 dl</em></div>'
# E day
E_='<img class=bgj src=steps.png><img class=big src=water.png><div class=low></div>'+hd('Nachmittag','15:20 · Zeit zu trinken')
import math
def arc(t): # t 0..1
    a=math.pi*(1-t); return 196+150*math.cos(a),690-92*math.sin(a)
E_+='<div class=et><strong>1,0 l</strong><span>Noch 1,5 l bis heute Abend</span></div><div class=eb>+ 2,5 dl</div>'
E_+=f'<svg class=path viewBox="0 0 393 800"><path d="M46 690A150 92 0 0 1 346 690" stroke="#ffffff33" stroke-width="3" fill="none"/><path d="M46 690A150 92 0 0 1 196 598" stroke="{G}" stroke-width="3" fill="none"/></svg>'
for t,k,n,o in [(0,'sleep','Schlaf',1),(.25,'steps','Schritte',1),(.5,'water','Wasser',2),(.75,'train','Training',0),(1,'sugar','Zuckerfrei',0)]:
    x,y=arc(t); r=33 if o==2 else 25
    E_+=f'<div class="gl nd {"on" if o==1 else "cur" if o==2 else ""}" style="left:{x-r}px;top:{y-r}px;width:{2*r}px;height:{2*r}px">{ic("check" if o==1 else k,28 if o==2 else 22,"#00140A" if o else "#fff",3 if o==1 else 2)}</div><small style="left:{x-45}px;top:{y+r+6}px">{n}</small>'
# F clearing
F='<div class=moon></div>'+hd('Dein Rudel','3 von 5 sind wach')
for f,x,y,h,on,z in [('sleep',-28,150,250,1,1),('train',212,158,232,1,1),('steps',98,196,300,1,2),('food',212,420,300,0,3),('water',-46,418,306,0,4)]:
    F+=f'<img class="g {"w" if on else "s"}" src={f}.png style="left:{x}px;top:{y}px;height:{h}px;z-index:{z}">'
F+='<div class=ground></div>'
F+=tag(18,350,'sleep','Schlaf','7 h 15',1)+tag(14,350,'train','Training','48 min',1,True)+tag(126,412,'steps','Schritte','8’240',1)
F+=tag(18,650,'water','Wasser','1,0 von 2,5 l',0)+tag(14,650,'sugar','Zuckerfrei','offen',0,True)
F+=f'<div class=fn>Tippe einen an, um ihn zu wecken</div>'
css+='''.ph{isolation:isolate;clip-path:inset(0 round 54px)}.st{position:relative;z-index:9}.st i{top:12px}.z{z-index:9}.sub{color:#c3cdc4;font-size:16px;margin-top:2px}.ph img{position:absolute}.path{position:absolute;inset:0;z-index:4;width:393px;height:800px}
.rock{height:760px;left:-14px;top:60px;filter:brightness(1.08)}.rock2{height:1050px;left:-90px;top:-40px;filter:blur(9px) brightness(.32)}.mist{position:absolute;inset:0;z-index:3;background:linear-gradient(#020A03d9,transparent 24%,transparent 72%,#020A03f2 92%)}
.tg{position:absolute;z-index:6;display:flex;align-items:center;gap:9px;padding:6px 15px 6px 6px;border-radius:30px;background:linear-gradient(160deg,#1e2a20d9,#0a140ccc);-webkit-backdrop-filter:blur(14px)}.tg.rt{}.tx b{font-size:15px;display:block;line-height:1.15}.tx span{font-size:13px;color:#c3cdc4}
.dot{width:38px;height:38px;border-radius:50%;display:grid;place-items:center;background:#ffffff1f}.dot.on{background:#2BE24B;box-shadow:0 0 22px #2be24b99}.abar{z-index:8;background:linear-gradient(160deg,#2a352ce6,#0d170fe6)}.abar b{font-size:15.5px}
.big{height:640px;left:-24px;top:70px;filter:brightness(1.1)}.bgj{height:1000px;left:-95px;top:-90px;filter:blur(14px) brightness(.5)}.low{position:absolute;inset:0;background:linear-gradient(#020A03e0,transparent 26%,transparent 46%,#020A03f0 68%,#020A03)}
.et{position:absolute;left:24px;top:466px;z-index:5}.et strong{font-size:58px;letter-spacing:-2px;line-height:1}.et span{display:block;color:#d5ddd6;font-size:15px;margin-top:4px}.eb{position:absolute;right:20px;top:470px;z-index:5;background:#2BE24B;color:#00140A;font-weight:700;font-size:18px;border-radius:28px;padding:16px 24px}
.nd{position:absolute;z-index:6;border-radius:50%;display:grid;place-items:center;background:#1a241c}.nd.on{background:#1fae3b}.nd.cur{background:#2BE24B;box-shadow:0 0 34px #2be24bb3}small{position:absolute;width:90px;text-align:center;font-size:13.5px;font-weight:600;z-index:6}
.moon{position:absolute;left:46px;top:90px;width:300px;height:300px;background:radial-gradient(closest-side,#2be24b52,#2be24b14 60%,transparent)}.g.w{filter:brightness(1.15) drop-shadow(0 0 12px #2be24b40)}.g.s{filter:brightness(.42)}
.ground{position:absolute;left:0;right:0;bottom:0;height:200px;background:linear-gradient(transparent,#020A03 70%);z-index:5}.fn{position:absolute;bottom:44px;left:0;right:0;text-align:center;font-size:15px;color:#d5ddd6;z-index:7}'''
o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
for t,p,b in [('D · Der Fels','Jede Gewohnheit ist ein Griff nach oben.',D),('E · Ein Tag','Die Szene zeigt, was jetzt dran ist.',E_),('F · Das Rudel','Jeder Gorilla steht für eine Gewohnheit.',F)]: o+=f'<div class=col><h2>{t}</h2><p>{p}</p><div class=ph>{b}</div></div>'
open('v2.html','w').write(o+'</div>')
