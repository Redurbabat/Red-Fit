import math
ns={}; exec(open('gen.py').read().split('# A\n')[0],ns); ic=ns['ic']; I=ns['I']
I['back']='<path d="M15 5l-7 7 7 7"/>'; I['dots']='<path d="M5 12h.01M12 12h.01M19 12h.01"/>'; I['bulb']='<path d="M9 18h6M10 21h4M8 14a6 6 0 1 1 8 0c-.8.8-1 1.500-1 2.500H9c0-1-.2-1.700-1-2.500z"/>'
G='#2BE24B'; A='#E7CFA0'
st='<div class=st><b>9:41</b><i></i></div>'
def glass(h,p):
    top=.158+(.853-.158)*(1-p); w=h*180/354; k=1-p
    l=.078+.05*k; rr=.92-.045*k
    surf=f'<div style="position:absolute;left:{w*l}px;top:{h*top-h*.016}px;width:{w*(rr-l)}px;height:{h*.036}px;border-radius:50%;background:radial-gradient(ellipse at 55% 25%,#e6f5ff,#8fc3e4 55%,#4f8db4);opacity:.92;box-shadow:0 0 0 .7px #d8f0ff,0 1px 2px #0a2a3d88"></div>' if 0<p<.97 else ''
    f=f'<img class=wa src=p-full.png style="height:{h}px;clip-path:inset({top*100 if p<.97 else 0}% -9% 0 -9%)">' if p>0 else ''
    return f'<div class=gls style="width:{w}px;height:{h}px"><img src=p-empty.png style="height:{h}px">{f}{surf}</div>'
def dots(v): return '<div class=dt>'+''.join(f'<i class="{"f" if x else ""}{" n" if k==6 else ""}"></i>' for k,x in enumerate(v))+'</div>'
def niche(y,flip,items):
    o=f'<div class="ni {"fl" if flip else ""}" style="top:{y}px"><div class=w1></div><div class=w2></div></div><div class="ed {"fl" if flip else ""}" style="top:{y+146}px"></div>'
    for k,(html,on,p,name,val,wk,dy) in enumerate(items):
        x=[20,206][k]
        o+=f'<div class="ob {"on" if on else "off"}" style="left:{x}px;width:167px;bottom:{800-y-141+dy}px"><div class=lt></div><div class=sh></div><div class=rf>{html}</div></div>'
        o+=f'<div class=gr style="left:{x+10}px;top:{y+152}px"><i style="width:{p*100}%"></i></div>'
        o+=f'<div class="lb {"on" if on else ""}" style="left:{x-2}px;top:{y+164}px"><b>{ic("check",15,G,3.6) if on else ""}{name}</b><span>{val}</span>{dots(wk)}</div>'
    return o
im=lambda n,w,st='':f'<img src=p-{n}.png style="width:{w}px;{st}">'
O=f'<div class=top></div>{st}<div class="hd z"><div><h1>Dein Regal</h1><p class=sub>4 von 6 leuchten heute</p></div><span class="gl rd">{ic("plus",22,G)}</span></div>'
O+=niche(134,0,[(glass(116,.4),0,.4,'Wasser','1,0 von 2,5 l',[0,1,0,1,0,0,0],0),(im('moon',118),1,1,'Schlaf','7 h 15',[0,1,0,1,0,1,1],-4)])
O+=niche(350,1,[(im('shoe',150),1,1,'Schritte','8’240',[0,1,1,0,1,0,1],0),(im('mat',146),1,1,'Dehnen','10 min',[1,0,1,1,0,1,1],2)])
O+=niche(566,0,[(im('sugar',118),1,1,'Zuckerfrei','4 Tage in Folge',[1,1,0,1,1,1,1],0),(im('book',70),0,0,'Lesen','Heute noch offen',[1,1,0,0,1,1,0],0)])
def det(name,hero,big,sub,title,chart,ins,act,prog,stats):
    sts=''.join(f'<div><b>{a}</b><span>{b}</span></div>' for a,b in stats)
    return f'<div class=hero><img class=shz src=p-shelf.png><div class=spot></div>{hero}<div class=he></div><div class="gr hg"><i style="width:{prog*100}%"></i></div></div>{st}<div class="hd z d"><span class="gl rd">{ic("back",22,"#fff")}</span><b class=nm>{name}</b><span class="gl rd">{ic("dots",22,"#fff",3)}</span></div><div class=big><strong>{big}</strong><span>{sub}</span></div><div class=ct>{title}</div><div class=chart>{chart}</div><div class=stt>{sts}</div><div class=ins>{ic("bulb",24,A)}<p>{ins}</p></div><div class=act>{act}</div>'
D=['Mo','Di','Mi','Do','Fr','Sa','So']
def row(cells,vals=None): return '<div class=wk>'+''.join(f'<div class="{"td" if i==6 else ""}"><div class=ce>{c}</div>{"<em>"+vals[i]+"</em>" if vals else ""}<b>{D[i]}</b></div>' for i,c in enumerate(cells))+'</div>'
pb=lambda t,k='':f'<div class="pb {k}">{t}</div>'; auto=f'<div class="auto gl">{ic("check",20,G,3)} Kommt von selbst aus Apple Health</div>'
def mark(y,t,v): return f'<div class=mk style="top:{y}px"><i></i><b>{v}</b><span>{t}</span></div>'
W=det('Wasser',f'<div class=ho style="left:216px;bottom:26px"><div class=sh></div><div class=rf>{glass(266,.4)}</div></div>','1,0 l','von 2,5 l heute','Deine Woche',row([glass(80,p) for p in [.8,1,.6,1,.9,.3,.4]],['2,0','2,5','1,5','2,6','2,3','0,8','1,0']),'Am Wochenende bleibt dein Glas halb leer. <b>Nach 14 Uhr</b> trinkst du am wenigsten.',pb('+ 2 dl')+pb('+ 3 dl')+pb('+ 5 dl')+pb('Andere','gl alt'),.4,[('1,8 l','im Schnitt'),('2 von 7','Ziel geschafft'),('2,6 l','bester Tag')])
moon=lambda p,s=42:f'<div class=mn style="width:{s}px;height:{s}px"><img src=p-moon.png style="width:{s*1.221}px;left:{-s*.11}px;top:{-s*.099}px"><i style="transform:translateX({(p*1.06)*100}%)"></i></div>'
M=det('Schlaf','<div class=ho style="left:141px;bottom:12px"><div class="lt b"></div><div class=sh></div><div class=rf>'+im('moon',236)+'</div></div>','7 h 15','23:06 bis 06:21','Je voller der Mond, desto näher am Ziel',row([moon(p) for p in [.97,1.1,.7,1.1,.82,1.1,1.1]],['6:50','7:30','5:20','7:10','6:00','8:10','7:15']),'Nach Nächten über 7 Stunden schaffst du im Training <b>mehr Wiederholungen</b>.',auto,1,[('6 h 53','im Schnitt'),('4 von 7','Ziel geschafft'),('8 h 10','beste Nacht')])
bar=lambda v:f'<div class="br {"g" if v>=.72 else ""}" style="height:{v*78}px"></div>'
P=det('Schritte','<div class=ho style="left:80px;bottom:24px"><div class=sh></div><div class=rf>'+im('shoe',300)+'</div></div>','8’240','Ziel 8’000 geschafft','Deine Woche','<div class=goal></div>'+row([bar(v) for v in [.62,.96,.73,.5,.82,.38,.74]],['6,9','10,7','8,1','5,6','9,1','4,2','8,2']),'Dienstag ist dein stärkster Tag. <b>Am Samstag</b> fehlten dir 3’800 Schritte.',auto,1,[('7’543','im Schnitt'),('4 von 7','Ziel geschafft'),('10’700','bester Tag')])
cube='<svg width=30 height=29 viewBox="0 0 30 29"><path d="M15 2l11 5.500L15 13 4 7.500z" fill="#fff"/><path d="M4 7.500L15 13v13L4 20.500z" fill="#d5d8d8"/><path d="M26 7.500L15 13v13l11-5.500z" fill="#aeb4b5"/></svg>'
ok=[1,1,0,1,1,1,0, 1,1,1,1,1,0,1, 1,1,1,1,1,0,1, 1,1,0,1,1,1,1]
mon='<div class=mo4>'+''.join(f'<u>{d}</u>' for d in D)+''.join(f'<div class="{"td" if i==27 else ""}">{"<s></s>" if x else cube}</div>' for i,x in enumerate(ok))+'</div>'
# best run 6 (14-19), current 4 plus today
Z=det('Zuckerfrei','<div class=ho style="left:150px;bottom:24px"><div class=sh></div><div class=rf>'+im('sugar',222)+'</div></div>','4 Tage','in Folge · Rekord 6','Dein Monat · Würfel = Tag mit Zucker',mon,'Zucker gibt es meist <b>am Wochenende</b>. Noch zwei Tage bis zu deinem Rekord.',f'<div class="auto gl">{ic("check",20,G,3)} Heute geschafft</div>',1,[('23 Tage','ohne Zucker'),('5 Tage','mit Zucker'),('6 Tage','dein Rekord')])
bk=lambda h,c:f'<div class=sp style="height:{h}px;filter:{c}"></div>' if h else '<div class=sp0></div>'
B=det('Lesen','<div class=ho style="left:206px;bottom:22px"><div class=sh></div><div class=rf>'+im('book',148)+'</div></div>','0 min','Ziel 15 min · heute offen','Ein Buchrücken für jeden Tag',row([bk(h,c) for h,c in [(60,'brightness(1.7)'),(80,'hue-rotate(-115deg) brightness(1.9) saturate(1.3)'),(44,'hue-rotate(75deg) brightness(1.9) saturate(1.2)'),(0,''),(66,'brightness(1.7)'),(74,'hue-rotate(-150deg) brightness(1.7) saturate(1.5)'),(0,'')]],['15','22','10','–','17','20','–']),'Du liest fast immer <b>nach 21 Uhr</b>. An Trainingstagen fällt es oft aus.',pb('Timer starten')+pb('Minuten eintragen','gl alt'),0,[('12 min','im Schnitt'),('4 von 7','Ziel geschafft'),('84 min','diese Woche')])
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
.act{position:absolute;bottom:26px;left:20px;right:20px;display:flex;gap:9px}.pb{flex:1;height:54px;border-radius:27px;display:grid;place-items:center;font-weight:700;font-size:16px;background:#2BE24B;color:#00140A}.pb.alt{background:#ffffff1c;color:#fff}.auto{flex:1;height:52px;border-radius:26px;display:flex;align-items:center;justify-content:center;gap:9px;font-size:15px;color:#ece8dc}
/* detailed version: s = 393/861 scales the shelf picture */
.ni{position:absolute;left:0;right:0;height:160px;z-index:1}.fl{transform:scaleX(-1)}.w1,.w2{position:absolute;inset:0;background:url(p-shelf.png) 0 0/393px;}.w1{bottom:30px;-webkit-mask:linear-gradient(#000 45%,transparent)}.w2{background-position:0 -190px;-webkit-mask:linear-gradient(transparent 12%,#000 62%)}
.ed{position:absolute;left:0;right:0;height:14px;z-index:4;background:url(p-shelf.png) 0 -336px/393px}
.ob{z-index:3}.ob .lt{width:210px;height:190px;background:radial-gradient(closest-side,#ffe9bd45,transparent)}.on .lt{opacity:1}.rf{position:relative;-webkit-box-reflect:below -3px linear-gradient(transparent 84%,#0007)}.rf img{display:block}.rf .gls img{position:absolute}
.off .rf{filter:brightness(.62)}.off .rf:has(.gls){filter:brightness(.95)}.wa{filter:saturate(.62) brightness(1.08)}.on .rf{filter:brightness(1.16)}
.sh{height:12px;width:80%;margin-bottom:-5px}
.gr{position:absolute;width:147px;height:3px;border-radius:2px;background:#1b1509;box-shadow:inset 0 1px 1px #000,0 .6px 0 #fff5;z-index:5}.gr i{display:block;height:3px;border-radius:2px;background:linear-gradient(90deg,#17b437,#5cff7a);box-shadow:0 0 7px #2be24bcc,0 0 16px #2be24b66}
.hg{left:30px;right:30px;width:auto;bottom:11.5px;height:3.5px}.hg i{height:3.5px}
.lb:before{display:none}.lb{z-index:6}.lb b{font-size:15.5px;line-height:18px}.lb span{display:block;line-height:17px;font-size:13.5px}
.dt{display:flex;gap:5px;justify-content:center;margin-top:3px}.dt i{width:5px;height:5px;border-radius:50%;box-shadow:inset 0 0 0 1px #cdb27a99}.dt .f{background:#e2c486;box-shadow:0 0 5px #e2c48688}.dt .n{box-shadow:inset 0 0 0 1px #2be24b}.dt .f.n{background:#2be24b;box-shadow:0 0 6px #2be24b}
.top{background:none}.hint{bottom:14px;height:0;display:none}
.hero{height:408px}.shz{width:441px;left:-24px;top:8px}.spot{background:linear-gradient(#030604 4%,transparent 14%),linear-gradient(90deg,#030604b8,transparent 58%),linear-gradient(transparent 97%,#030604)}
.he{position:absolute;left:-24px;width:441px;bottom:3px;height:17px;background:url(p-shelf.png) 0 -377px/441px;z-index:4}.hero .ho{z-index:3}.ho .rf{filter:brightness(1.1)}.ho .rf:has(.gls){filter:none}
.big{top:134px}.ct{top:424px;font-size:16px}.chart{top:448px}.ce{height:86px;border-bottom:4px solid;border-image:linear-gradient(#f0dcb0,#8d7142 60%,#2a2010) 1}
.stt{position:absolute;top:592px;left:24px;right:24px;display:flex;border-top:.7px solid #cdb27a55;border-bottom:.7px solid #cdb27a55}.stt div{flex:1;text-align:center;padding:9px 0 8px}.stt div+div{border-left:.7px solid #cdb27a55}.stt b{display:block;font-size:16.5px}.stt span{font-size:13px;color:#bdb9ad}
.ins{top:660px;align-items:center}.ins p{font-size:15px;line-height:1.33}.act{bottom:22px}.pb,.auto{height:50px}
.br{border-radius:3px 3px 0 0;box-shadow:inset 0 1.5px 0 #fff6,inset 1px 0 0 #fff3}.br.g{background:repeating-linear-gradient(0deg,#0000 0 2px,#00000012 2px 3px),linear-gradient(90deg,#94743c,#f8e7bd 32%,#c9a662 60%,#7f6231)}.goal{top:29px}
.mo4{gap:1px 0}.mo4>div{height:26px}.mo4 u{text-decoration:none;font-size:13px;color:#aeb3ab;line-height:18px}.mo4 s{width:20px;height:20px;background:radial-gradient(circle at 35% 30%,#f0dcb066,#cdb27a14);border-width:1.6px}.mo4 svg{width:26px;height:25px}
.sp{background:url(p-spine.png) center/100% 100%;border-radius:2px;box-shadow:inset 1px 0 0 #fff3}
.hero:after{content:'';position:absolute;left:0;right:0;bottom:0;height:3.5px;background:#030604;z-index:4}
.ce{border-image:none;border-bottom:0;padding-bottom:4px;background:linear-gradient(#f3dfb2,#a98a52 45%,#4a3a1e) bottom/100% 3.5px no-repeat}
.mo4 u{background:none!important;box-shadow:none!important;border:0!important}
.off .gls{filter:none!important}.off .rf:has(.gls){filter:none}.on .rf:has([src*=moon]){filter:brightness(1.02)}.ho .rf:has([src*=moon]){filter:none}
.hd h1{margin-top:-4px}
'''
def page(f,l):
    o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
    for t,p,b in l: o+=f'<div class=col><h2>{t}</h2><p>{p}</p><div class=ph>{b}</div></div>'
    open(f,'w').write(o+'</div>')
page('n1.html',[('1 · Das Regal','Die Rille im Gold zeigt, wie weit du bist.',O),('2 · Wasser','Das Glas füllt sich, jeden Tag eines.',W),('3 · Schlaf','Je mehr Schlaf, desto voller der Mond.',M)])
page('n2.html',[('4 · Schritte','Gold heisst Ziel geschafft.',P),('5 · Zuckerfrei','Würfel zeigen die Tage mit Zucker.',Z),('6 · Lesen','Jeder Lesetag wird ein Buch.',B)])
