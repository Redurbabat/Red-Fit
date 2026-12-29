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

import random
st=st.replace('9:41','18:04')
D=['Mo','Di','Mi','Do','Fr','Sa','So']
pb=lambda t,k='':f'<div class="pb {k}">{t}</div>'
I['house']='<path d="M4 11l8-7 8 7v9h-5v-6H9v6H4z"/>'; I['db']='<path d="M3 9v6M6 7v10M18 7v10M21 9v6M6 12h12"/>'; I['fork']='<path d="M7 3v18M4 3v5a3 3 0 0 0 6 0V3M17 21v-8c-2 0-3-2-3-5s1.500-5 3-5z"/>'; I['chart']='<path d="M4 4v16h16M7 15l4-5 3 3 5-7"/>'; I['cal']='<path d="M4 6h16v14H4zM4 10h16M8 3v5M16 3v5"/>'; I['fl']='<path d="M12 3c1 4 5 6 5 11a5 5 0 0 1-10 0c0-2 1-3 2-4 .5 1.500 1 2 2 2 0-3-1-5 1-9z"/>'; I['play']='<path d="M7 5l12 7-12 7z" fill="currentColor"/>'; I['cam']='<path d="M4 8h4l1.500-2h5L16 8h4v11H4z"/><circle cx="12" cy="13" r="3.200"/>'; I['chev']='<path d="M9 5l7 7-7 7"/>'
GO='#E9CF9B'
DEF=f"""<defs><linearGradient id=gl x1=0 x2=1><stop stop-color=#a07c3f /><stop offset=.5 stop-color=#f7e6bd /><stop offset=1 stop-color=#d9b673 /></linearGradient><linearGradient id=ga x1=0 x2=0 y1=0 y2=1><stop stop-color=#e9cf9b stop-opacity=.42 /><stop offset=1 stop-color=#e9cf9b stop-opacity=0 /></linearGradient><linearGradient id=gg x1=0 x2=1><stop stop-color=#17b437 /><stop offset=1 stop-color=#5cff7a /></linearGradient><filter id=gw x=-30% y=-60% width=160% height=220%><feGaussianBlur stdDeviation=3.2 result=b /><feMerge><feMergeNode in=b /><feMergeNode in=SourceGraphic /></feMerge></filter></defs>"""
def path(P):
    d=f'M{P[0][0]:.1f} {P[0][1]:.1f}'
    for i in range(len(P)-1):   # monotone-ish smoothing, never overshoots much
        (x0,y0),(x1,y1)=P[i],P[i+1]; m=lambda a,b:(b[1]-a[1])/(b[0]-a[0])
        s0=0 if i==0 else (0 if m(P[i-1],P[i])*m(P[i],P[i+1])<=0 else (m(P[i-1],P[i])+m(P[i],P[i+1]))/2)
        s1=0 if i==len(P)-2 else (0 if m(P[i],P[i+1])*m(P[i+1],P[i+2])<=0 else (m(P[i],P[i+1])+m(P[i+1],P[i+2]))/2)
        k=(x1-x0)/3; d+=f'C{x0+k:.1f} {y0+k*s0:.1f} {x1-k:.1f} {y1-k*s1:.1f} {x1:.1f} {y1:.1f}'
    return d
T=lambda x,y,t,a='middle',c='#b9b5a8',w=500,s=13:f'<text x={x} y={y} text-anchor={a} fill="{c}" font-size={s} font-weight={w}>{t}</text>'
def bub(x,y,t,W=352):
    w=len(t)*7.6+20; bx=max(0,min(W-w,x-w/2)); by=y-38 if y>44 else y+14
    return f'<line x1={x} x2={x} y1={y} y2=200 stroke=#fff5 stroke-width=1 /><rect x={bx} y={by} width={w} height=25 rx=12.5 fill=#f4e4c0 />{T(bx+w/2,by+17,t,c="#1b1406",w=700)}<circle cx={x} cy={y} r=9 fill=#2be24b44 /><circle cx={x} cy={y} r=5 fill=#2BE24B stroke=#fff stroke-width=1.6 />'
svg=lambda h,b,w=352:f'<svg width={w} height={h} viewBox="0 0 {w} {h}" style="display:block;overflow:visible">{DEF}{b}</svg>'
tabs=lambda on:'<div class="tb gl">'+''.join(f'<div class="{"on" if n==on else ""}">{ic(i,23,G if n==on else "#cfd2cc",2)}<span>{n}</span></div>' for i,n in [('house','Heute'),('db','Training'),('fork','Ernährung'),('chart','Analyzer'),('dots','Mehr')])+'</div>'
def hero(h,obj,groove,segs=0,hd=''):
    s=''.join(f'<i style="flex:1;width:auto;{"" if k<groove else "background:none;box-shadow:none"}"></i>' for k in range(segs)) if segs else f'<i style="width:{groove*100}%"></i>'
    return f'<div class="hero h2" style="height:{h}px"><img class=shz src=p-shelf.png style="top:auto;bottom:-40px"><div class=spot></div>{obj}<div class=he></div><div class="gr hg {"sg" if segs else ""}">{s}</div></div>{st}{hd}'
ho=lambda l,b,n,w:f'<div class=ho style="left:{l}px;bottom:{b}px"><div class=lt style="opacity:.8;width:{w*1.3}px;height:{w*1.1}px"></div><div class=sh></div><div class=rf>{im(n,w)}</div></div>'
def hd(t,r='dots',back=0):
    l='<span class="gl rd">'+ic("back",22,"#fff")+'</span><b class=nm>'+t+'</b>' if back else '<b class=ttl>'+t+'</b>'
    return f'<div class="hd z d">{l}<span class="gl rd">{ic(r,22,"#fff",2.2)}</span></div>'
at=lambda y,b,c='':f'<div class="at {c}" style="top:{y}px">{b}</div>'
# 1 HEUTE
H=hero(400,ho(168,24,'gorilla',226),3,4,f'<div class="hd z d"><span class="gl pill">{ic("fl",19,"#ff9d3c",2.2)}<b>12 Wochen</b></span><span class="gl rd">{ic("cal",21,"#fff",2)}</span></div>')
H+='<div class=big style="top:150px"><span>Hallo Redur</span><strong style="margin-top:6px">3 von 4</strong><span>Trainings<br>diese Woche</span></div>'
H+=at(412,f'<div class=nx><div><b>Push</b><span>6 Übungen · etwa 48 min</span></div><div class="pb st2">{ic("play",18,"#00140A",2)}Starten</div></div>')
H+=f'<div class=mini><div class="ni"><div class=w1></div><div class=w2></div></div><div class=ed></div></div>'
for k,(o,p,n,v) in enumerate([(im('plate',92),.62,'Essen','1’420 kcal'),(glass(70,.4),.4,'Wasser','1,0 l'),(im('moon',64),1,'Schlaf','7 h 15'),(im('shoe',88),1,'Schritte','8’240')]):
    x=[8,115,197,290][k]; w=[96,72,78,94][k]
    H+=f'<div class="ob on" style="left:{x}px;width:{w}px;bottom:{800-608+(-3 if k==2 else 2 if k==0 else 0)}px"><div class=sh></div><div class=rf>{o}</div></div><div class=gr style="left:{x+6}px;width:{w-12}px;top:618px"><i style="width:{p*100}%"></i></div><div class=l4 style="left:{x-8}px;width:{w+16}px;top:630px"><b>{n}</b><span>{v}</span></div>'
H+=at(672,f'<div class=two><div>{ic("cam",20,GO,2)}<span>Check-in <b>morgen</b></span></div><div>{ic("check",20,G,3)}<span>Regal <b>4 von 6</b></span></div></div>')+tabs('Heute')
homes=H
# 2 TRAINING
vol=[7.2,8.1,7.8,9.0,8.6,10.1,9.7,11.3]; old=[6.1,6.4,6.9,6.6,7.4,7.1,7.7,7.9]
X=lambda i,n,w=352:8+i*(w-16)/(n-1); Y=lambda v,lo,hi,h=118,t=14:t+(h-t)*(1-(v-lo)/(hi-lo))
def lines(v,lo,hi,h=118): return [(X(i,len(v)),Y(a,lo,hi,h)) for i,a in enumerate(v)]
P1=lines(vol,5,12); P0=lines(old,5,12)
grid=''.join(f'<line x1=0 x2=352 y1={y:.0f} y2={y:.0f} stroke=#ffffff14 />' for y in (14,49,84,118))
c1=grid+f'<path d="{path(P0)}" fill=none stroke=#ffffff66 stroke-width=1.6 stroke-dasharray="3 5" stroke-linecap=round /><path d="{path(P1)}L{P1[-1][0]} 118L{P1[0][0]} 118Z" fill=url(#ga) /><path d="{path(P1)}" fill=none stroke=url(#gl) stroke-width=3 stroke-linecap=round filter=url(#gw) />'
for i,(x,y) in enumerate(P1[:-1]): c1+=f'<circle cx={x} cy={y} r=2.6 fill=#0b0f0b stroke=#f0dcae stroke-width=1.5 />'
c1+=bub(P1[-1][0],P1[-1][1],'11,3 t').replace('y2=200','y2=118')+''.join(T(X(i,8),137,f'KW {k}','start' if i==0 else 'end' if i==7 else 'middle') for i,k in ((0,45),(2,47),(5,50),(7,52)))
mus=[('Brust',14,1),('Rücken',16,1),('Beine',7,0),('Schultern',11,1),('Arme',9,0)]
c2=''
for i,(n,s,ok) in enumerate(mus):
    y=12+i*25; k=236/22
    c2+=T(0,y+5,n,'start','#ece8dc')+f'<rect x=74 y={y-4} width=236 height=8 rx=4 fill=#ffffff14 /><rect x={74+10*k} y={y-7} width={8*k} height=14 rx=3 fill=#2be24b22 stroke=#2be24b88 stroke-width=.8 /><rect x=74 y={y-4} width={s*k} height=8 rx=4 fill="{"url(#gl)" if ok else "#7d6b45"}" /><circle cx={74+s*k} cy={y} r=6 fill="{GO if ok else "#7d6b45"}" stroke=#0a0d0a stroke-width=2 />'+T(352,y+5,s,'end','#fff',700)
TR=hero(292,ho(140,24,'bar',240),3,4,hd('Training','plus'))+'<div class=big style="top:112px"><strong>11,3 t</strong><span>diese Woche</span></div>'
TR+=at(306,'<div class=cl><b>Bewegtes Gewicht</b><span><i class=k1></i>jetzt <i class=k0></i>davor</span></div>'+svg(144,c1))
TR+=at(490,'<div class=cl><b>Sätze pro Muskel</b><span><i class=k2></i>guter Bereich</span></div>'+svg(130,c2))
TR+=f'<div class=act style="bottom:92px">{pb("Push starten")}{pb("Alle Pläne","gl alt")}</div>'+tabs('Training')
# 3 ERNÄHRUNG
hrs=[(6,0),(8,380),(10,410),(12.5,980),(15,1130),(18,1420)]; us=[(6,0),(8,350),(11,470),(13,1050),(16,1250),(19,1900),(22,2250)]
hx=lambda t:8+(t-6)/16*336; hy=lambda v:14+104*(1-v/2500)
Q=[(hx(a),hy(b)) for a,b in hrs]; U=[(hx(a),hy(b)) for a,b in us]
c3=f'<line x1=0 x2=352 y1={hy(2300)} y2={hy(2300)} stroke=#2be24b stroke-width=1.4 stroke-dasharray="4 5" />'+T(0,hy(2300)+16,'Ziel 2’300','start','#7cf08f')+f'<line x1=0 x2=352 y1=118 y2=118 stroke=#ffffff22 /><path d="{path(U)}" fill=none stroke=#ffffff66 stroke-width=1.6 stroke-dasharray="3 5" /><path d="{path(Q)}L{Q[-1][0]} 118L{Q[0][0]} 118Z" fill=url(#ga) /><path d="{path(Q)}" fill=none stroke=url(#gl) stroke-width=3 stroke-linecap=round filter=url(#gw) />'
c3+=''.join(f'<circle cx={hx(a)} cy={hy(b)} r=4 fill=#0b0f0b stroke=#f0dcae stroke-width=1.8 />' for a,b in ((8,380),(12.5,980)))+bub(*Q[-1],'1’420').replace('y2=200','y2=118')+''.join(T(hx(t),137,f'{t} Uhr' if t!=22 else '22',a) for t,a in ((6,'start'),(12,'middle'),(18,'middle'),(22,'end')))
def tube(n,v,z,col,hi):
    p=v/z; h=112; f=h*p
    return f'<div class=tu><div class=tg><div class=tf style="height:{f}px;background:linear-gradient(90deg,#0006,#0000 28%,#fff5 40%,#0000 55%,#0005),{col};box-shadow:0 0 16px {col}66"><u style="background:{hi}"></u></div><em style="bottom:25%"></em><em style="bottom:50%"></em><em style="bottom:75%"></em></div><div><b>{n}</b><strong>{v} g</strong><span>von {z} g</span></div></div>'
E_=hero(292,ho(122,20,'plate',262),.62,0,hd('Ernährung','plus'))+'<div class=big style="top:104px"><strong>1’420</strong><span>kcal · noch 880</span></div>'
E_+=at(306,'<div class=cl><b>Dein Tag</b><span><i class=k1></i>heute <i class=k0></i>sonst</span></div>'+svg(144,c3))
E_+=at(488,'<div class=cl><b>Nährstoffe</b></div><div class=tus>'+tube('Protein',96,150,'#3f93b5','#a9d8ea')+tube('Kohlenh.',142,250,'#bd8433','#f0d3a0')+tube('Fett',52,75,'#8373b8','#cdc3ea')+'</div>')
E_+=f'<div class=act style="bottom:92px">{pb("Essen eintragen")}{pb("Scannen","gl alt")}</div>'+tabs('Ernährung')
# 4 KÖRPER
wt=[84.2,84.0,84.1,83.7,83.5,83.6,83.2,83.0,82.9,82.9,82.6,82.4]
wx=lambda i:8+i*13.6; wy=lambda v:12+124*(1-(v-79.4)/(84.8-79.4)); W1=[(wx(i),wy(v)) for i,v in enumerate(wt)]
xe=wx(11); xf=wx(24)
c4=''.join(f'<line x1=0 x2=352 y1={wy(v):.0f} y2={wy(v):.0f} stroke=#ffffff14 />{T(352,wy(v)-4,f"{v}","end")}' for v in (84,82))
c4+=f'<line x1=0 x2=352 y1={wy(80)} y2={wy(80)} stroke=#2be24b stroke-width=1.4 stroke-dasharray="4 5" />'+T(0,wy(80)-6,'Ziel 80 kg','start','#7cf08f')
c4+=f'<path d="M{xe} {wy(82.4)}L{xf} {wy(80.5)}L{xf} {wy(79.5)}Z" fill=#2be24b22 /><path d="M{xe} {wy(82.4)}L{xf} {wy(80)}" stroke=#2be24b stroke-width=2 stroke-dasharray="2 6" stroke-linecap=round /><circle cx={xf} cy={wy(80)} r=5 fill=#0b0f0b stroke=#2BE24B stroke-width=2 />'
c4+=f'<path d="{path(W1)}L{xe} 136L{W1[0][0]} 136Z" fill=url(#ga) /><path d="{path(W1)}" fill=none stroke=url(#gl) stroke-width=3 stroke-linecap=round filter=url(#gw) />'+bub(xe,wy(82.4),'82,4 kg').replace('y2=200','y2=136')
c4+=T(0,156,'Okt.','start')+T(xe,156,'heute',c='#fff',w=700)+T(xf,156,'April')
def meas(n,v,d,pts,good):
    P=[(4+i*20,30-22*(a-min(pts))/(max(pts)-min(pts))) for i,a in enumerate(pts)]
    g=f'<path d="{path(P)}" fill=none stroke=url(#gl) stroke-width=2.4 stroke-linecap=round /><circle cx={P[-1][0]} cy={P[-1][1]} r=4 fill=#2BE24B />'
    return f'<div class=ms><span>{n}</span><b>{v}</b>{svg(38,g,92)}<em>{d}</em></div>'
K=hero(330,ho(158,22,'scale',214),.43,0,hd('Körper','plus',1))+'<div class=big style="top:126px"><strong>82,4</strong><span>kg · 1,8 weniger<br>seit Oktober</span></div>'
K+=at(344,'<div class=cl><b>Weg zum Ziel</b><span><i class=k1></i>Gewicht <i class=k3></i>Prognose</span></div>'+svg(162,c4))
K+=at(546,'<div class=mss>'+meas('Taille','86 cm','3 weniger',[89,88.6,88,87,86],1)+meas('Brust','104 cm','1 mehr',[103,103.1,103.4,103.8,104],1)+meas('Oberarm','37 cm','0,5 mehr',[36.5,36.5,36.7,36.8,37],1)+'</div>')
K+=at(672,f'<div class=two><div>{ic("cam",20,GO,2)}<span>Fotos <b>vergleichen</b></span></div><div>{ic("plus",20,G,2.6)}<span>Masse <b>eintragen</b></span></div></div>')+tabs('Analyzer')
# 5 ANALYZER: the day as a gold clock, then two curves in one picture
def pol(r,t): a=(t/24)*2*math.pi-math.pi/2; return 130+r*math.cos(a),130+r*math.sin(a)
def arc(r,a,b,col,w,ex=''):
    x0,y0=pol(r,a); x1,y1=pol(r,b); L=1 if (b-a)%24>12 else 0
    return f'<path d="M{x0:.1f} {y0:.1f}A{r} {r} 0 {L} 1 {x1:.1f} {y1:.1f}" fill=none stroke="{col}" stroke-width={w} stroke-linecap=round {ex}/>'
ck='<circle cx=130 cy=130 r=127 fill=#060a07d9 stroke=url(#gl) stroke-width=3 /><circle cx=130 cy=130 r=119 fill=none stroke=#e9cf9b33 />'
for i in range(96):
    r1=117; r2=111 if i%4 else 106; x,y=pol(r1,i/4); u,v=pol(r2,i/4); ck+=f'<line x1={x:.1f} y1={y:.1f} x2={u:.1f} y2={v:.1f} stroke=#e9cf9b stroke-opacity={.35 if i%4 else .9} stroke-width={.8 if i%4 else 1.3} />'
for t in (0,6,12,18): x,y=pol(95,t); ck+=T(round(x,1),round(y+5,1),t if t else 24,c='#ece2c8',w=600,s=14)
ck+='<circle cx=130 cy=130 r=76 fill=none stroke=#ffffff14 stroke-width=11 />'+arc(76,23.1,24+6.35,'#a9c4ef',11,'filter=url(#gw) ')+arc(76,19,20,'#2BE24B',11,'stroke-opacity=.55 ')+arc(76,19,20,'#8dffa0',2)
for t in (8,12.5,15,18): x,y=pol(76,t); ck+=f'<circle cx={x:.1f} cy={y:.1f} r=6 fill=#f7e6bd stroke=#1b1406 stroke-width=2 />'
ck+=T(130,122,'Schlaf',c='#cfcabb')+T(130,153,'7 h 15',c='#fff',w=800,s=30)
sl=[6.8,7.5,5.3,7.2,6.0,8.2,7.25]; vo=[0,4.1,0,3.0,0,4.2,0]
sx=lambda i:28+i*49.3; sy=lambda v:12+66*(1-(v-4.5)/4.2)
c5=''
for i,v in enumerate(vo):
    if v: hh=v/4.2*62; c5+=f'<rect x={sx(i)-12} y={118-hh} width=24 height={hh} rx=3 fill=url(#gl) opacity=.92 />'
S7=[(sx(i),sy(v)) for i,v in enumerate(sl)]
c5+=f'<line x1=0 x2=352 y1=118 y2=118 stroke=#c9a662 stroke-width=2 /><path d="{path(S7)}" fill=none stroke=#a9c4ef stroke-width=2.8 stroke-linecap=round filter=url(#gw) />'+''.join(f'<circle cx={x} cy={y} r=3.6 fill=#0b0f0b stroke=#cfe0fb stroke-width=1.8 />' for x,y in S7)+''.join(T(sx(i),137,d,c='#fff' if i==6 else '#b9b5a8',w=700 if i==6 else 500) for i,d in enumerate(D))
A5=f'<div class="hero h2" style="height:410px"><img class=shz src=p-shelf.png style="top:auto;bottom:-40px"><div class=spot style="background:linear-gradient(#030604 4%,transparent 18%)"></div><div class=clk>{svg(260,ck,260)}</div><div class=he></div><div class="gr hg"><i style="width:100%"></i></div></div>{st}{hd("Analyzer","cal")}'
A5+=at(420,'<div class=lg><span><i style="background:#a9c4ef"></i>Schlaf</span><span><i style="background:#f7e6bd"></i>Essen</span><span><i style="background:#2BE24B"></i>Training um 19 Uhr</span></div>')
A5+=at(452,'<div class="sgm gl"><b>7 T</b><span>30 T</span><span>90 T</span><span>1 J</span></div>')
A5+=at(506,'<div class=cl><b>Schlaf und Training</b><span><i class=k4></i>Schlaf <i class=k5></i>bewegt</span></div>'+svg(142,c5))
A5+=at(682,f'<div class=ins2>{ic("bulb",22,A)}<p>Nach <b>über 7 Stunden Schlaf</b> bewegst du mehr.</p></div>')+tabs('Analyzer')
# 6 VERLAUF: a year as gold studs, exactly 164 training days
random.seed(7); days=list(range(364)); wt_=[1+1.6*(d//7)/52 if d%7 in (1,3,5) else .28 for d in days]
pick=set()
while len(pick)<164: pick.add(random.choices(days,wt_)[0])
pick.add(361)
while len(pick)>164: pick.discard(random.choice([d for d in pick if d!=361]))
c6=''
for d in days:
    x=3.4+(d//7)*6.76; y=6+(d%7)*11.5
    c6+=f'<circle cx={x:.1f} cy={y:.1f} r=2.7 fill="{["#8d7142","#d9b673","#fff0c9"][random.choice([0,1,1,2])] if d in pick else "#ffffff17"}" />'
c6+=''.join(T(3+i*88 if i<4 else 352,101,m,'start' if i<4 else 'end') for i,m in enumerate(['Jan.','April','Juli','Okt.','Dez.']))
def rec(n,v,d,pts):
    P=[(4+i*17,34-26*(a-min(pts))/(max(pts)-min(pts))) for i,a in enumerate(pts)]
    g=f'<path d="{path(P)}L{P[-1][0]} 40L4 40Z" fill=url(#ga) /><path d="{path(P)}" fill=none stroke=url(#gl) stroke-width=2.4 stroke-linecap=round /><circle cx={P[-1][0]} cy={P[-1][1]} r=4 fill=#2BE24B />'
    return f'<div class=rc><div><b>{n}</b><span>{d}</span></div>{svg(42,g,112)}<strong>{v}</strong></div>'
V=hero(330,ho(200,20,'cup',158),1,0,hd('Verlauf','cal',1))+'<div class=big style="top:126px"><strong>164</strong><span>Trainings dieses Jahr<br>beste Serie 12 Wochen</span></div>'
V+=at(346,'<div class=cl><b>Dein Jahr</b><span>heller = mehr Gewicht</span></div>'+svg(106,c6))
V+=at(500,'<div class=cl><b>Rekorde</b></div>'+rec('Bankdrücken','92,5 kg','2,5 kg mehr',[80,82.5,82.5,85,87.5,90,92.5])+rec('Kniebeuge','120 kg','5 kg mehr',[100,105,107,110,110,115,120])+rec('Kreuzheben','140 kg','10 kg mehr',[110,115,120,122,130,130,140]))+tabs('Heute')
css+="""
.h2 .shz{width:441px}.h2 .spot{background:linear-gradient(#030604 4%,transparent 22%),linear-gradient(90deg,#030604cc,transparent 62%)}.ho .lt{background:radial-gradient(closest-side,#ffe9bd38,transparent)}
.ttl{font-size:30px;letter-spacing:-.6px}.pill{height:44px;border-radius:22px;display:flex;align-items:center;gap:7px;padding:0 15px 0 11px;font-size:15px}.big strong{font-size:46px}
.sg{display:flex;gap:7px;background:none;box-shadow:none}.sg i{background-color:#17b437}.sg i[style*=none]{background:#1b1509!important;box-shadow:inset 0 1px 1px #000!important}
.at{position:absolute;left:20px;right:20px;z-index:5}.cl{display:flex;justify-content:space-between;align-items:center;margin-bottom:9px}.cl b{font-size:16.5px}.cl span{font-size:13px;color:#c9c4b5;display:flex;align-items:center;gap:6px}.cl i{width:16px;height:3px;border-radius:2px;margin-left:6px}.k1{background:#e9cf9b}.k0{background:repeating-linear-gradient(90deg,#fff9 0 3px,#0000 3px 6px)}.k2{background:#2be24b55;height:10px!important;border:1px solid #2be24b99}.k3{background:repeating-linear-gradient(90deg,#2be24b 0 3px,#0000 3px 6px)}.k4{background:#a9c4ef}.k5{background:#e9cf9b;width:10px!important;height:10px!important}
.nx{display:flex;justify-content:space-between;align-items:center}.nx b{font-size:22px;display:block}.nx span{font-size:14.5px;color:#cfcabb}.st2{flex:none!important;width:142px;height:52px!important;display:flex!important;gap:8px;align-items:center;justify-content:center}
.mini{position:absolute;left:0;right:0;top:478px;height:160px}.mini .ed{top:136px}.mini .ni{top:-10px}.l4{position:absolute;text-align:center;z-index:6}.l4 b{display:block;font-size:14px;line-height:17px}.l4 span{font-size:13px;color:#d3cebf;line-height:16px;white-space:nowrap}
.two{display:flex;gap:10px}.two>div{flex:1;height:44px;border-top:.7px solid #cdb27a66;border-bottom:.7px solid #cdb27a66;display:flex;align-items:center;gap:9px;justify-content:center;font-size:14px;color:#d8d3c5}.two b{color:#fff}
.tb{position:absolute;left:14px;right:14px;bottom:14px;height:62px;border-radius:31px;display:flex;align-items:center;z-index:9;background:#151a16f2}.tb div{flex:1;display:grid;justify-items:center;gap:2px}.tb span{font-size:11px;color:#cfd2cc}.tb .on span{color:#2BE24B;font-weight:700}
.tus{display:flex;gap:6px}.tu{flex:1;display:flex;gap:9px;align-items:flex-end}.tu b{display:block;font-size:13.5px;color:#dcd8ca;font-weight:500}.tu strong{display:block;font-size:19px;margin:2px 0}.tu span{font-size:13px;color:#b9b5a8}.tg{width:32px;height:112px;border-radius:5px 5px 9px 9px;position:relative;overflow:hidden;flex:none;background:linear-gradient(90deg,#ffffff38,#ffffff08 25%,#ffffff1c 60%,#ffffff30);box-shadow:inset 0 0 0 1px #ffffff33,inset 0 2px 0 #e9cf9b,inset 0 -5px 6px #ffffff33}.tf{position:absolute;left:2px;right:2px;bottom:3px;border-radius:0 0 7px 7px}.tf u{position:absolute;left:0;right:0;top:-3px;height:6px;border-radius:50%}.tg em{position:absolute;left:50%;width:9px;height:1px;background:#f2dfb4cc}
.mss{display:flex}.ms{flex:1;padding:0 0 0 12px;border-left:.7px solid #cdb27a55}.ms:first-child{border:0;padding-left:0}.ms span{font-size:13.5px;color:#cfcabb;display:block}.ms b{font-size:19px;display:block;margin:2px 0 3px}.ms em{font-style:normal;font-size:13px;color:#8df09d;display:block;margin-top:4px}
.clk{position:absolute;left:66px;top:112px;z-index:5;filter:drop-shadow(0 12px 18px #000)}.lg{display:flex;justify-content:center;gap:20px;font-size:13.5px;color:#dcd8ca}.lg i{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:7px}
.sgm{display:flex;height:40px;border-radius:20px;align-items:center;padding:3px}.sgm>*{flex:1;text-align:center;font-size:14px;line-height:34px}.sgm b{background:linear-gradient(#f4e2b8,#c7a363);color:#1b1406;border-radius:17px}
.ins2{display:flex;gap:10px;align-items:center}.ins2 p{font-size:14.5px;color:#e3dfd3}.ins2 b{color:#fff}
.rc{display:flex;align-items:center;height:62px;border-top:.7px solid #cdb27a44}.rc>div{flex:1}.rc b{font-size:15.5px;display:block}.rc span{font-size:13px;color:#8df09d}.rc strong{width:84px;text-align:right;font-size:18px}
"""
def page(f,l):
    o=f'<meta charset=utf-8><style>{css}</style><div class=all>'
    for t,p,b in l: o+=f'<div class=col><h2>{t}</h2><p>{p}</p><div class=ph>{b}</div></div>'
    open(f,'w').write(o+'</div>')


old=ho(168,24,'gorilla',226); assert old in H
V=[('kugel','GOLDADER','Kugel aus Marmor. Jedes Training<br>legt eine neue Goldader hinein.',182,26,200),('panther','VELOR','Panther. Ruhig, stark und elegant,<br>passt für Frauen und Männer.',176,26,196),('baum','OROVIA','Goldener Baum. Jede Gewohnheit<br>lässt ein neues Blatt wachsen.',181,26,212),('atlas','KARAT','Atlas mit Goldring. Dein Tag hat<br>24 Stunden, also bis 24 Karat.',178,26,196)]
css+=""".all{width:1830px!important;max-width:none!important;justify-content:center}.nmk{position:absolute;left:0;right:0;top:65px;text-align:center;z-index:9;font-size:17px;letter-spacing:5px;text-indent:5px;font-weight:600;color:#ecd6a5}.pill{padding:0 13px 0 9px!important}.icn{width:62px;height:62px;border-radius:15px;background:radial-gradient(circle at 50% 25%,#3a4031,#0b100c 75%);position:relative;overflow:hidden;flex:none;box-shadow:inset 0 0 0 1px #e9cf9b55}.icn img{position:absolute;left:50%;top:50%}.hdr{display:flex;gap:14px;align-items:center;height:78px;margin-bottom:12px}.hdr h2{font-size:22px;letter-spacing:1px}.hdr p{font-size:14.5px;margin:2px 0 0;line-height:1.3}"""

I['note']='<path d="M9 18V6l10-2v12"/><circle cx="6.500" cy="18" r="2.500"/><circle cx="16.500" cy="16" r="2.500"/>'
I['leaf']='<path d="M5 19C5 9 11 5 20 4c0 9-4 15-13 15M5 21c1-5 4-8 9-10"/>'
I['wave']='<path d="M4 10v4M8 7v10M12 4v16M16 8v8M20 10v4"/>'
I['loop']='<path d="M12 12c-2-3-4-4-6-4a4 4 0 0 0 0 8c2 0 4-1 6-4s4-4 6-4a4 4 0 0 1 0 8c-2 0-4-1-6-4z"/>'
I['globe']='<circle cx="12" cy="12" r="8.500"/><path d="M3.500 12h17M12 3.500c5 5 5 12 0 17M12 3.500c-5 5-5 12 0 17"/>'
I['dice']='<rect x="4.500" y="4.500" width="15" height="15" rx="3.500"/><path d="M9 9h.01M15 9h.01M12 12h.01M9 15h.01M15 15h.01" stroke-width="2.600"/>'
I['clock']='<circle cx="12" cy="12" r="8.500"/><path d="M12 7v5l3.500 2"/>'
I['talk']='<path d="M4 5h16v11h-8l-5 4v-4H4z"/><path d="M8.500 10.500h7"/>'
I['sun']='<circle cx="12" cy="12" r="4"/><path d="M12 3v2.500M12 18.500V21M3 12h2.500M18.500 12H21M5.600 5.600l1.800 1.800M16.600 16.600l1.800 1.800M5.600 18.400l1.800-1.800M16.600 7.400l1.800-1.800"/>'
fam=[('zinar','Audeo Fit','Training','RED Fit',2),('note','Audeo Bit','Musik','RED Bit',0),('leaf','Audeo Ion','Notizen, Schule','RED ION',0),('loop','Audeo Loop','KI-Aufträge','RED Loop',0),('globe','Audeo Atlas','Dokus','RED Atlas',0),('dice','Audeo Poly','Partyspiel','BBT-Poly',0),('talk','Audeo Lern','Lernen','RED-KURD',0),('sun','Audeo Home','Alltag','BABAT RED',0),('clock','Audeo Uhr','Uhr','RED-Uhr',0)]
body=H.replace(old,ho(182,26,'kugel',200)).replace(' Wochen</b>','</b>')+'<div class=nmk style="letter-spacing:-.4px;text-indent:0;font-size:25px;font-weight:700;color:#fff;text-transform:none">amagi<x-d>.</x-d> fit</div>'
cells=''
for i,n,m,o_,s in fam:
    inner='<img src=p-kugel.png style="width:104px;transform:translate(-50%,-43%)">' if i=='zinar' else f'<div class=gi>{ic(i,58,"#efd9a6",1.5)}</div>'
    cells+=f'<div class=fc><div class="icn big3 {"hot" if s==2 else ""}">{inner}</div><b>{n}</b><span>{m}</span><em>{o_}</em></div>'
css+=""".big3{width:104px;height:104px;border-radius:25px;background:linear-gradient(#0a0e0ba8,#0a0e0ba8),url(p-shelf.png) center 30%/420px}.hot{box-shadow:0 0 0 2px #2be24b,0 0 30px #2be24b55}.gi{position:absolute;inset:0;display:grid;place-items:center;filter:drop-shadow(0 0 9px #e9cf9b77)}.fg{display:grid;grid-template-columns:repeat(3,190px);gap:28px 14px;margin-top:26px}.fc{display:grid;justify-items:center;text-align:center}.fc b{font-size:22px;margin-top:12px;letter-spacing:-.3px}.fc span{font-size:15px;color:#ecd6a5;margin-top:1px;line-height:1.25}.fc em{font-style:normal;font-size:14px;color:#a9ada6;margin-top:4px}.pn{width:600px}.pn h1{font-size:40px;letter-spacing:-1px}.pn p{font-size:18px;color:#d5d2c6;line-height:1.4;margin-top:8px}.wr{display:flex;gap:70px;padding:50px 60px;align-items:center}"""

I['bar2']='<path d="M3 10v4M6 7v10M18 7v10M21 10v4M6 12h12"/>'
A=[('bar2','Fit','Training',1),('note','Bit','Musik',0),('leaf','Ion','Notizen',0),('loop','Loop','KI-Aufträge',0),('globe','Atlas','Dokus',0),('dice','Poly','Partyspiel',0),('talk','Lern','Lernen',0),('sun','Home','Alltag',0),('clock','Uhr','Uhr',0)]
tiles=''.join(f'<div class="tc"><div class="el sm {"hot" if h else ""}">{ic(x,40,"#f4f4f0",1.6)}<x-d class=dt></x-d></div><div><strong>amagi<x-d>.</x-d> {n.lower()}</strong><em>{m}</em></div></div>' for x,n,m,h in A)
alts=''.join(f'<div class="el a"><b>{n}<x-d>.</x-d></b><em>{m}</em></div>' for n,m in [('ask','der erste Mensch'),('runa','das Geheimnis'),('kairos','der Moment'),('maat','die Wahrheit')])
css+=""".cuhead{display:flex;gap:28px;align-items:center;justify-content:flex-start}.cuhead p{font-size:20px}.pn h1{font-size:54px!important}.el{position:relative;display:grid;place-items:center;align-content:center;border-radius:22px;border:1.5px solid #e2c27a;background:linear-gradient(#0a0e0b9c,#0a0e0bcc),url(p-shelf.png) center 30%/460px}.el b{font-weight:700;letter-spacing:-1px;background:linear-gradient(135deg,#fff6dc,#e8bd62 55%,#ffe6a8);-webkit-background-clip:text;color:transparent}.el i{position:absolute;left:14px;top:10px;font-style:normal;color:#ffe9b8;font-size:18px;font-weight:600}.main{width:170px;height:170px;flex:none;box-shadow:0 0 44px #f0c96a55}.main b{font-size:84px;line-height:1}.main span{font-size:19px;color:#fff0cf}.sm{width:74px;height:74px;border-radius:18px;flex:none}.sm b{font-size:36px}.hot{box-shadow:0 0 0 2px #2be24b,0 0 22px #2be24b55}.fg{grid-template-columns:repeat(3,1fr)!important;gap:20px 10px!important;margin-top:34px!important}.pn{width:650px!important}.tc{display:flex;gap:12px;align-items:center}.tc strong{display:block;font-size:18px;letter-spacing:-.2px;white-space:nowrap}.tc em{font-style:normal;font-size:15px;color:#c3c6bf}.pn h3{font-size:19px;color:#d5d2c6;margin:34px 0 14px}.alt{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}.a{height:148px;border-color:#ffffff33}.a b{font-size:46px;line-height:1.1;background:none;color:#f2f2ee}.a i{color:#c3c6bf;font-size:15px}.a span{font-size:17px}.a em{font-style:normal;font-size:14px;color:#c3c6bf}"""
css+="""x-d{color:#2be24b}.wy{font-size:140px;font-weight:750;letter-spacing:-7px;line-height:.95}.wp{font-size:21px!important;margin-top:14px!important}.sm{border-color:#ffffff33}.sm svg{filter:none!important}.dt{position:absolute;right:9px;bottom:9px;width:9px;height:9px;border-radius:9px;background:#2be24b}.tc strong{font-size:19px;letter-spacing:-.5px}.fg{gap:20px 6px!important}.tc{gap:10px!important}.a{height:112px}.a b{font-size:38px;letter-spacing:-1.2px}"""
open('fam.html','w').write(f'<meta charset=utf-8><style>{css}</style><div class=wr><div class=ph style="flex:none">{body}</div><div class=pn><div class=wy>amagi<x-d>.</x-d></div><p class=wp>Sumerisch für Freiheit. Über 4000 Jahre alt.</p><div class=fg>{tiles}</div><h3>Andere uralte Wörter</h3><div class=alt>{alts}</div></div></div>')
