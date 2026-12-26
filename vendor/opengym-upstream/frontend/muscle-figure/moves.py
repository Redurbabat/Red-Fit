# Joint angles of RED Fit's own moves -> motion file for both bodies.
import json,sys
R=sys.argv[1]
FING={'index_01':65,'index_02':75,'index_03':20,'middle_01':75,'middle_02':95,'middle_03':15,'ring_01':80,'ring_02':80,'ring_03':20,'little_01':72,'little_02':65,'little_03':40}
GRIP={k:{'flexion':v} for k,v in FING.items()}
GRIP.update({'thumb_01':{'flexion':-13,'abduction':15,'rotation':11},'thumb_02':{'flexion':9},'thumb_03':{'flexion':53}})
FEET={'heel':{'prop':'floor'},'ball':{'prop':'floor'}}
SQ={'thigh':{'abduction':5.33,'rotation':4.65},'foot':{'inversion':4.25}}
poses={};clips={}
def pose(n,a,grip=True,**k): poses[n]={'step':True,'angles':{**(GRIP if grip else {}),**a},**k}
def clip(n,a,b,up,hold,down,**k):
    clips[n]={'loop':True,'keys':[{'time':0,'pose':a},{'time':up,'pose':b},{'time':up+hold,'pose':b},{'time':round(up+hold+down,2),'pose':a},{'time':round(up+hold+down+.4,2),'pose':a}],**k}
def stand(n,a,**k): pose(n,{**SQ,**a},hold=FEET,**k)
ua=lambda f=0,ab=0,r=0,h=0:{'horizontal':h,'flexion':f,'abduction':ab,'rotation':r}
stand('curl_1',{'upper_arm':ua(3,-6),'forearm':{'flexion':10},'radius':{'supination':-15}})
stand('curl_2',{'upper_arm':ua(14,-6),'forearm':{'flexion':132},'radius':{'supination':-5}})
clip('bizepscurl','curl_1','curl_2',1.2,.3,1.6)
stand('press_1',{'upper_arm':ua(0,65,85,20),'forearm':{'flexion':105},'radius':{'supination':-165}})
stand('press_2',{'upper_arm':ua(0,150,85,10),'forearm':{'flexion':18},'radius':{'supination':-165}})
clip('schulterdruecken','press_1','press_2',1.3,.3,1.7)
stand('lat_1',{'upper_arm':ua(4,-6),'forearm':{'flexion':14},'radius':{'supination':-80}})
stand('lat_2',{'upper_arm':ua(0,76,0,14),'forearm':{'flexion':14},'radius':{'supination':-90}})
clip('seitheben','lat_1','lat_2',1.1,.3,1.7)
stand('front_1',{'upper_arm':ua(8,-6),'forearm':{'flexion':10},'radius':{'supination':-150}})
stand('front_2',{'upper_arm':ua(88,0),'forearm':{'flexion':8},'radius':{'supination':-160}})
clip('frontheben','front_1','front_2',1.1,.3,1.7)
stand('tri_1',{'upper_arm':ua(160,0),'forearm':{'flexion':120},'radius':{'supination':-80}})
stand('tri_2',{'upper_arm':ua(168,0),'forearm':{'flexion':8},'radius':{'supination':-80}})
clip('trizepsdruecken','tri_1','tri_2',1.2,.3,1.7)
# hinge: the trunk leans by dorsiflexion + thigh - shin; the arms hang straight down
stand('rdl_1',{'upper_arm':ua(6,-4),'forearm':{'flexion':4},'radius':{'supination':-150}})
L=52
stand('rdl_2',{'root':{'flexion':66},'thigh':{'flexion':80,'abduction':5,'rotation':5},'shin':{'flexion':18},'foot':{'dorsiflexion':4,'inversion':4},'upper_arm':ua(L,-4),'forearm':{'flexion':4},'radius':{'supination':-150},'neck_01':{'flexion':-8},'neck_02':{'flexion':-8},'head':{'flexion':-8}})
clip('kreuzheben','rdl_1','rdl_2',1.8,.2,1.3)
row={'root':{'flexion':56},'thigh':{'flexion':74,'abduction':5,'rotation':5},'shin':{'flexion':28},'foot':{'dorsiflexion':10,'inversion':4},'neck_01':{'flexion':-8},'neck_02':{'flexion':-8},'head':{'flexion':-8}}
stand('row_1',{**row,'upper_arm':ua(50,0),'forearm':{'flexion':4},'radius':{'supination':-150}})
stand('row_2',{**row,'upper_arm':ua(-14,14),'forearm':{'flexion':84},'radius':{'supination':-150},'scapula':{'protraction':-8}})
clip('rudern','row_1','row_2',1.0,.3,1.5)
BALL={'ball':{'prop':'floor'}}
arms={'upper_arm':ua(2,-8),'forearm':{'flexion':8},'radius':{'supination':-75}}
pose('calf_1',{**SQ,**arms},grip=False,hold=BALL)
pose('calf_2',{**SQ,**arms,'foot':{'dorsiflexion':-38,'inversion':2},'toes':{'extension':38}},grip=False,hold=BALL)
clip('wadenheben','calf_1','calf_2',.9,.4,1.2)
up={'neck_01':{'flexion':15.6},'neck_02':{'flexion':15.6},'head':{'flexion':15.6},'upper_arm':ua(-32.9),'radius':{'supination':-165}}
lie={'upper_back':{'prop':'floor'},'heel':{'prop':'floor'},'ball':{'prop':'floor'}}
pose('bridge_1',{'root':{'flexion':-94},'neck_01':{'flexion':3},'neck_02':{'flexion':3},'head':{'flexion':3},'upper_arm':ua(-8),'radius':{'supination':-165},'thigh':{'flexion':42,'rotation':6.9},'shin':{'flexion':113},'foot':{'dorsiflexion':-15}},grip=False,hold=lie)
pose('bridge_2',{'root':{'flexion':-113.2},**up,'thigh':{'flexion':.5,'rotation':6.9},'shin':{'flexion':113},'foot':{'dorsiflexion':1.5}},grip=False,hold=lie)
clip('hueftheben','bridge_1','bridge_2',1.1,.6,1.4)
BODY={'body':{'prop':'floor'}}
flat={'root':{'flexion':-90},'upper_arm':ua(4,4),'radius':{'supination':-160}}
pose('leg_1',{**flat,'thigh':{'flexion':6},'shin':{'flexion':4},'foot':{'dorsiflexion':-30}},grip=False,hold=BODY)
pose('leg_2',{**flat,'thigh':{'flexion':86},'shin':{'flexion':6},'foot':{'dorsiflexion':-30}},grip=False,hold=BODY)
clip('beinheben','leg_1','leg_2',1.4,.2,1.8)
bench={'root':{'flexion':-90},'thigh':{'flexion':-10,'abduction':16},'shin':{'flexion':82},'foot':{'dorsiflexion':2}}
B={'back':{'prop':'pad'}}
pose('bench_1',{**bench,'upper_arm':ua(0,58,0,-14),'forearm':{'flexion':100},'radius':{'supination':-165}},hold=B,setup='flachbank')
pose('bench_2',{**bench,'upper_arm':ua(86,16),'forearm':{'flexion':6},'radius':{'supination':-165},'scapula':{'protraction':4}},hold=B,setup='flachbank')
clip('bankdruecken','bench_2','bench_1',1.6,.2,1.2,setup='flachbank')
def lunge(L1,L2,ankle,ball_y,back,up):
    """Both legs from the path of the hip: feet stay, the trunk is upright. Sagittal plane, front ankle at z 0."""
    from math import sin,cos,acos,atan2,degrees as deg,radians as rad,hypot
    def knee(hip,foot):
        z,y=hip[0]-foot[0],hip[1]-foot[1]; d=hypot(z,y)
        shin=atan2(z,y)+acos((L2*L2+d*d-L1*L1)/(2*L2*d))
        kz,ky=foot[0]+L2*sin(shin),foot[1]+L2*cos(shin)
        return deg(shin),deg(atan2(kz-hip[0],hip[1]-ky))
    leg=L1+L2; step=.86*leg; n=6
    # the ankle's axis is oblique, so the trunk tips a little and lifts the foot behind: measured, and taken back here
    def rear(h,u=0): h=rad(h); return (-step+.03*u-back*cos(h)+up*sin(h), ball_y+.008-.038*u+back*sin(h)+up*cos(h))
    # as high as both legs reach, down to the rear knee just over the floor
    z1,z2=-.42*leg,-.47*leg
    top=min((((.985*leg)**2-(z1-f[0])**2)**.5+f[1]) for f in ((0,ankle),rear(28)))
    low=ankle+.52*leg
    keys=[]
    for i in range(n+1):
        u=i/n; h=28+37*u; hip=(z1+(z2-z1)*u,top+(low-top)*u); a,t=knee(hip,(0,ankle)); s,tl=knee(hip,rear(h,u))
        g=lambda v:round(v,2)
        pose(f'lunge_{i}',{'upper_arm':ua(3,-8),'forearm':{'flexion':8},'radius':{'supination':-75},
         'thigh_r':{'flexion':g(t)},'shin_r':{'flexion':g(t+a)},'foot_r':{'dorsiflexion':g(a)},
         'thigh_l':{'flexion':g(tl)},'shin_l':{'flexion':g(tl+s)},'foot_l':{'dorsiflexion':g(s-h)},'toes_l':{'extension':g(h)}},hold=SPLIT)
    at=lambda u:acos(1-2*u)/3.14159265
    T0,D,H,U=.2,1.5,.2,1.3; P=lambda i:f'lunge_{i}'
    K=[{'time':0,'pose':P(0)},{'time':T0,'pose':P(0),'hold':{a:PIN for a in SPLIT}}]
    K+=[{'time':round(T0+D*at(i/n),3),'pose':P(i),'pass':True} for i in range(1,n)]
    K+=[{'time':T0+D,'pose':P(n)},{'time':round(T0+D+H,3),'pose':P(n)}]
    K+=[{'time':round(T0+D+H+U*at(1-i/n),3),'pose':P(i),'pass':True} for i in range(n-1,0,-1)]
    K+=[{'time':round(T0+D+H+U,3),'pose':P(0)},{'time':round(T0+D+H+U+.4,3),'pose':P(0)}]
    clips['ausfallschritt']={'loop':True,'keys':K}
PIN={'pin':True}
SPLIT={'heel_r':{'prop':'floor'},'ball_r':{'prop':'floor'}}
setups={'flachbank':{'props':[
 {'id':'pad','kind':'box','at':[0,.36,-1.2],'size':[.3,.09,1.0],'finish':'padding','edge':.02},
 {'id':'leg_a','kind':'box','at':[0,.16,-.85],'size':[.08,.31,.08],'finish':'steel','edge':.01},
 {'id':'leg_b','kind':'box','at':[0,.16,-1.55],'size':[.08,.31,.08],'finish':'steel','edge':.01},
 {'id':'foot_a','kind':'box','at':[0,.02,-.85],'size':[.44,.04,.08],'finish':'steel','edge':.01},
 {'id':'foot_b','kind':'box','at':[0,.02,-1.55],'size':[.44,.04,.08],'finish':'steel','edge':.01}]}}
def pin(n,names,reach=None,**more):
    keys=clips[n]['keys']; first=keys[0]['pose']
    for k in keys[1:]: k['time']=round(k['time']+.2,2)
    keys.insert(1,{'time':.2,'pose':first,'hold':{**{a:PIN for a in names},**more}})
    if reach:
        for q in {k['pose'] for k in keys}: poses[q]['reach']=reach
for n in ('bizepscurl','schulterdruecken','seitheben','frontheben','trizepsdruecken'): pin(n,['heel','ball'])
for n in ('kreuzheben','rudern'): pin(n,['heel','ball'],['thigh'])
pin('wadenheben',['ball'])
pin('hueftheben',['heel','ball'],upper_back={'prop':'floor'})
order=['bankdruecken','kreuzheben','rudern','schulterdruecken','seitheben','frontheben','bizepscurl','trizepsdruecken','ausfallschritt','hueftheben','wadenheben','beinheben']
def write(path,**head): json.dump({**head,'poses':poses,'clips':{k:clips[k] for k in order},'setups':setups},open(R+path,'w'))
lunge(.4224,.3995,.0591,.014,.1012,.0505); write('/motion/redfit.json')
lunge(.3943,.3749,.052,.0125,.0912,.0444); write('/motion/female/redfit.json',body='female')
