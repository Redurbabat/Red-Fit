import math
ns={}; exec(open('gen.py').read().split('# A\n')[0],ns); ic=ns['ic']; I=ns['I']
I['back']='<path d="M15 5l-7 7 7 7"/>'; I['dots']='<path d="M5 12h.01M12 12h.01M19 12h.01"/>'; I['bulb']='<path d="M9 18h6M10 21h4M8 14a6 6 0 1 1 8 0c-.8.8-1 1.500-1 2.500H9c0-1-.2-1.700-1-2.500z"/>'
G='#2BE24B'; A='#E7CFA0'
st='<div class=st><b>9:41</b><i></i></div>'
def glass(h,p):  # the same glass twice: the full one shows up to the water level
    top=.18+(1-.18-.17)*(1-p); w=h*160/335
    surf=f'<div style="position:absolute;left:{w*.105+w*.045*(1-p)*1.0}px;top:{h*top-h*.022}px;width:{w*.79-w*.09*(1-p)}px;height:{h*.05}px;border-radius:50%;background:radial-gradient(ellipse at 50% 30%,#d9efff,#86b9dc 60%,#5d93ba);opacity:.85;box-shadow:0 0 0 .7px #cfeaff"></div>' if p<.97 else ''
    return f'<div class=gls style="width:{w}px;height:{h}px"><img src=o-empty.png style="height:{h}px"><img src=o-full.png style="height:{h}px;clip-path:inset({top*100 if p<.97 else 0}% 0 0 0)">{surf}</div>' if p>0 else f'<div class=gls style="width:{w}px;height:{h}px"><img src=o-empty.png style="height:{h}px"></div>'
def obj(x,shelf,html,w,on,name,val,cls=''):
    return f'<div class="ob {"on" if on else "off"} {cls}" style="left:{x}px;width:{w}px;bottom:{800-shelf}px"><div class=lt></div><div class=sh></div>{html}</div><div class="lb {"on" if on else ""}" style="left:{x+w/2-85}px;top:{shelf+15}px"><b>{ic("check",15,G,3.6) if on else ""}{name}</b><span>{val}</span></div>'
S=[285,482,672]
O=f'<img class=shelf src=shelf.png><div class=top></div>{st}<div class="hd z"><div><h1>Dein Regal</h1><p class=sub>4 von 6 leuchten heute</p></div><span class="gl rd">{ic("plus",22,G)}</span></div>'
O+=obj(66,S[0]+1,glass(142,.4),68,0,'Wasser','1,0 von 2,5 l','wt')+obj(222,S[0]+3,'<img src=o-moon.png style="width:146px;margin-bottom:-8px">',146,1,'Schlaf','7 h 15','mo')
O+=obj(28,S[1]+5,'<img class=shoe src=o-shoe.png style="width:158px;margin-bottom:-1px">',158,1,'Schritte','8’240')+obj(226,S[1]+4,'<img src=o-mat.png style="width:138px">',138,1,'Dehnen','10 min')
O+=obj(38,S[2]-2,'<img src=o-sugar.png style="width:136px;margin-bottom:-5px">',136,1,'Zuckerfrei','4 Tage in Folge')+obj(222,S[2]-4,'<img src=o-book.png style="width:148px">',148,0,'Lesen','Heute noch offen')
O+=f'<div class="gl hint">Antippen trägt ein · Halten öffnet die Ansicht</div>'
def det(name,hero,big,sub,title,chart,ins,act):
    return f'<div class=hero><img class=shz src=shelf.png><div class=spot></div>{hero}</div>{st}<div class="hd z d"><span class="gl rd">{ic("back",22,"#fff")}</span><b class=nm>{name}</b><span class="gl rd">{ic("dots",22,"#fff",3)}</span></div><div class=big><strong>{big}</strong><span>{sub}</span></div><div class=ct>{title}</div><div class=chart>{chart}</div><div class=ins>{ic("bulb",24,A)}<p>{ins}</p></div><div class=act>{act}</div>'
D=['Mo','Di','Mi','Do','Fr','Sa','So']
def row(cells,vals=None): return '<div class=wk>'+''.join(f'<div class="{"td" if i==6 else ""}"><div class=ce>{c}</div>{"<em>"+vals[i]+"</em>" if vals else ""}<b>{D[i]}</b></div>' for i,c in enumerate(cells))+'</div>'
pb=lambda t,k='':f'<div class="pb {k}">{t}</div>'; auto=f'<div class="auto gl">{ic("check",20,G,3)} Kommt von selbst aus Apple Health</div>'
def mark(y,t,v): return f'<div class=mk style="top:{y}px"><i></i><b>{v}</b><span>{t}</span></div>'
W=det('Wasser',f'<div class=ho style="left:214px;bottom:19px"><div class=sh></div>{glass(262,.4)}</div>','1,0 l','von 2,5 l heute','Deine Woche',row([glass(78,p) for p in [.8,1,.6,1,.9,.3,.4]],['2,0','2,5','1,5','2,6','2,3','0,8','1,0']),'Am Wochenende bleibt dein Glas halb leer. <b>Nach 14 Uhr</b> trinkst du am wenigsten.',pb('+ 2 dl')+pb('+ 3 dl')+pb('+ 5 dl')+pb('Andere','gl alt'))
moon=lambda p,s=42:f'<div class=mn style="width:{s}px;height:{s}px"><img src=o-moon.png style="width:{s*1.38}px;left:{-s*.19}px;top:{-s*.17}px"><i style="transform:translateX({(p*1.06)*100}%)"></i></div>'
M=det('Schlaf','<div class=ho style="left:126px;bottom:9px"><div class="lt b"></div><div class=sh></div><img src=o-moon.png style="width:252px"></div>','7 h 15','23:06 bis 06:21','Je voller der Mond, desto näher am Ziel',row([moon(p) for p in [.97,1.1,.7,1.1,.82,1.1,1.1]],['6:50','7:30','5:20','7:10','6:00','8:10','7:15']),'Nach Nächten über 7 Stunden schaffst du im Training <b>mehr Wiederholungen</b>.',auto)
bar=lambda v:f'<div class="br {"g" if v>=.7 else ""}" style="height:{v*78}px"></div>'
P=det('Schritte','<div class=ho style="left:92px;bottom:15px"><div class=sh></div><img class=shoe src=o-shoe.png style="width:290px"></div>','8’240','Ziel 8’000 geschafft','Deine Woche','<div class=goal></div>'+row([bar(v) for v in [.62,.96,.7,.5,.82,.38,.74]],['6,9','10,7','8,1','5,6','9,1','4,2','8,2']),'Dienstag ist dein stärkster Tag. <b>Am Samstag</b> fehlen dir im Schnitt 3’800 Schritte.',auto)
cube='<svg width=30 height=29 viewBox="0 0 30 29"><path d="M15 2l11 5.500L15 13 4 7.500z" fill="#fff"/><path d="M4 7.500L15 13v13L4 20.500z" fill="#d5d8d8"/><path d="M26 7.500L15 13v13l11-5.500z" fill="#aeb4b5"/></svg>'
ok=[1,1,0,1,1,1,0, 1,1,1,1,1,0,1, 1,1,1,1,1,0,1, 1,1,0,1,1,1,1]
mon='<div class=mo4>'+''.join(f'<div class="{"td" if i==27 else ""}">{"<s></s>" if x else cube}</div>' for i,x in enumerate(ok))+'</div>'
# best run 6 (14-19), current 4 plus today
Z=det('Zuckerfrei','<div class=ho style="left:152px;bottom:12px"><div class=sh></div><img src=o-sugar.png style="width:226px"></div>','4 Tage','in Folge · Rekord 6','Dein Monat · Würfel = Tag mit Zucker',mon,'Drei von fünf Zuckertagen sind <b>am Wochenende</b>. Noch zwei Tage bis zu deinem Rekord.',f'<div class="auto gl">{ic("check",20,G,3)} Heute geschafft</div>')
bk=lambda h,c:f'<div class=sp style="height:{h}px;background:linear-gradient(90deg,#0006,#fff2 30%,#0000 60%,#0007),{c}"><i></i></div>' if h else '<div class=sp0></div>'
B=det('Lesen','<div class=ho style="left:116px;bottom:9px"><div class=sh></div><img src=o-book.png style="width:262px"></div>','0 min','Ziel 15 min · heute offen','Ein Buchrücken für jeden Tag',row([bk(h,c) for h,c in [(60,'#23392f'),(78,'#3a2a1d'),(46,'#1f2f3d'),(0,''),(66,'#23392f'),(74,'#40211f'),(0,'')]],['15','22','10','–','17','20','–']),'Du liest fast immer <b>nach 21 Uhr</b>. An Trainingstagen fällt es oft aus.',pb('Timer starten')+pb('Minuten eintragen','gl alt'))
css=open('gen.py').read().split("css='''")[1].split("'''")[0]+'''.ph{isolation:isolate;clip-path:inset(0 round 54px);background:#030604}.st{position:relative;z-index:9}.sub{color:#dcd9cf;font-size:16px;margin-top:2px}.z{z-index:9}.d{padding-top:16px}.nm{font-size:19px}
.shelf{position:absolute;width:446px;left:-27px;top:80px}.top{position:absolute;inset:0;background:linear-gradient(#030604 9%,transparent 26%,transparent 84%,#030604)}
.ob{position:absolute;z-index:3;display:grid;justify-items:center;align-items:end}.ob>*{grid-area:1/1}.ob img{display:block;position:relative}.gls{position:relative}.gls img{position:absolute;left:0;top:0}
.off>img,.off .gls{filter:brightness(.62) saturate(.8)}.wt.off .gls{filter:brightness(.95)}.shoe{filter:brightness(1.75) contrast(.95)}.lt{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);width:200px;height:180px;background:radial-gradient(closest-side,#ffe2a840,transparent);opacity:0}.on .lt{opacity:1}.mo .lt{width:260px;height:240px;background:radial-gradient(closest-side,#fff0cf4d,transparent)}
.sh{width:88%;height:13px;background:radial-gradient(closest-side,#000d,transparent);margin-bottom:-6px}
.lb{position:absolute;width:170px;text-align:center;z-index:5;text-shadow:0 1px 5px #000,0 0 10px #000}.lb:before{content:'';position:absolute;inset:-7px 12px;z-index:-1;border-radius:24px;background:#080c09a8;filter:blur(7px)}.lb b{font-size:15.5px;display:flex;gap:5px;justify-content:center;align-items:center}.lb span{font-size:13.5px;color:#d8d4c8}
.hint{position:absolute;left:22px;right:22px;bottom:26px;height:44px;border-radius:22px;text-align:center;line-height:44px;font-size:14px;color:#e9e6dc;background:#141a16cc;z-index:6}
.hero{position:absolute;top:0;left:0;right:0;height:420px;overflow:hidden}.shz{position:absolute;width:640px;left:-124px;top:-178px}.spot{position:absolute;inset:0;background:linear-gradient(#030604 2%,transparent 34%),linear-gradient(90deg,#030604cc,transparent 60%)}
.ho{position:absolute;display:grid;justify-items:center;align-items:end}.ho>*{grid-area:1/1}.ho img{display:block;position:relative}.ho .gls img{position:absolute}.lt.b{opacity:1;width:420px;height:400px;background:radial-gradient(closest-side,#fff0cf3d,transparent)}
.big{position:absolute;top:142px;left:24px;z-index:5;text-shadow:0 2px 14px #000}.big strong{font-size:50px;letter-spacing:-1.6px;line-height:1.05;display:block}.big span{font-size:16px;color:#ece8dc}
.ct{position:absolute;top:438px;left:24px;right:24px;font-size:16.5px;font-weight:700}.chart{position:absolute;top:470px;left:20px;right:20px}.wk{display:grid;grid-template-columns:repeat(7,1fr);text-align:center}.ce{height:84px;display:grid;place-items:end center;border-bottom:3px solid #b89a63}.wk em{font-style:normal;font-size:13px;color:#dcd9cf;display:block;margin-top:7px}.wk b{font-size:13px;color:#aeb3ab;font-weight:500}.wk .td b,.wk .td em{color:#fff;font-weight:700}
.mn{position:relative;border-radius:50%;overflow:hidden;margin-bottom:18px;box-shadow:0 0 14px #fff0cf33}.mn img{position:absolute}.mn i{position:absolute;inset:-1px;border-radius:50%;background:#060a07f0;box-shadow:0 0 5px #060a07}
.br{width:26px;border-radius:5px 5px 0 0;background:linear-gradient(90deg,#4a4334,#6d6248 35%,#3a3428)}.br.g{background:linear-gradient(90deg,#b08d4f,#f6e2b4 35%,#a07d42)}.goal{position:absolute;left:0;right:0;top:29px;border-top:1.5px dashed #ffffff80;z-index:3}
.mo4{display:grid;grid-template-columns:repeat(7,1fr);justify-items:center;gap:5px 0}.mo4>div{width:31px;height:29px;display:grid;place-items:center;border-radius:9px}.mo4 s{width:22px;height:22px;border-radius:50%;border:2px solid #cdb27a;background:#cdb27a26}.mo4 .td s{background:#2BE24B;border-color:#2BE24B;box-shadow:0 0 14px #2be24b88}.cb{width:25px;height:24px;background:url(o-sugar.png);background-size:174px;background-position:-51px -14px;border-radius:5px}
.cb{background:linear-gradient(135deg,#fff 48%,#cfd2d2 50%,#eceeee);transform:rotate(9deg);box-shadow:inset 0 0 4px #9aa,0 2px 5px #000}
.sp{width:27px;border-radius:3px 3px 0 0;position:relative}.sp i{position:absolute;left:3px;right:3px;top:9px;height:9px;border:solid #d9bd83;border-width:1.5px 0}.sp0{width:27px;height:3px}
.ins{position:absolute;top:640px;left:24px;right:24px;display:flex;gap:12px}.ins svg{flex:none}.ins p{font-size:15.5px;line-height:1.38;color:#e3dfd3}.ins b{color:#fff}
.act{position:absolute;bottom:26px;left:20px;right:20px;display:flex;gap:9px}.pb{flex:1;height:54px;border-radius:27px;display:grid;place-items:center;font-weight:700;font-size:16px;background:#2BE24B;color:#00140A}.pb.alt{background:#ffffff1c;color:#fff}.auto{flex:1;height:52px;border-radius:26px;display:flex;align-items:center;justify-content:center;gap:9px;font-size:15px;color:#ece8dc}'''
def page(f,l):
    o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
    for t,p,b in l: o+=f'<div class=col><h2>{t}</h2><p>{p}</p><div class=ph>{b}</div></div>'
    open(f,'w').write(o+'</div>')
page('r1.html',[('1 · Das Regal','Erledigt leuchtet, offen ist dunkel.',O),('2 · Wasser','Das Glas füllt sich, jeden Tag eines.',W),('3 · Schlaf','Je mehr Schlaf, desto voller der Mond.',M)])
page('r2.html',[('4 · Schritte','Gold heisst Ziel geschafft.',P),('5 · Zuckerfrei','Würfel zeigen die Tage mit Zucker.',Z),('6 · Lesen','Jeder Lesetag wird ein Buch.',B)])
