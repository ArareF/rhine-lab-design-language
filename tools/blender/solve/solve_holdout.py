import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
import cassette_layout as L
from pnp import *
yt=L.yt; T=L.T
la=L.LABEL; Bk=L.BLOCK
hB=L.BLOCK_FRONT_H
def F(x,y,h=T): return (x,yt(y),-h)
s_tr=L.SCREWS[0]['screw']; s_bl=L.SCREWS[1]['screw']
H=L.HATCH
hs0=(H['top_x0'],H['top_y']); hb0=(H['bot_x0'],H['bot_y']); hs1=(H['top_x0']+10*H['pitch'],H['top_y']); hb1=(H['bot_x0']+10*H['pitch'],H['bot_y'])
frames={
 27:[(F(334,195),(548,296.2)),(F(854,195),(623.8,258.7)),(F(854,419),(623.8,317)),(F(334,419),(548.8,356.2)),(F(344.7,302),(549.3,325.3)),(F(841,302),(623,289.5)),(F(*s_tr),(906.1,93.75)),
     (F(Bk['x0']+5,Bk['y0'],hB),(511.7,255)),(F(Bk['x1']+5,Bk['y0'],hB),(534.2,244.2)),(F(Bk['x1']+5,Bk['y1'],hB),(535,275)),(F(Bk['x0']+5,Bk['y1'],hB),(512,287.5))],
 28:[(F(334,195),(493,364.5)),(F(854,195),(585,328.3)),(F(854,419),(585,387.8)),(F(334,419),(494.2,427)),(F(344.7,302),(495.8,394)),(F(841,302),(584.2,359.5)),(F(*s_tr),(923.1,161.9)),(F(*s_bl),(454.9,888.75)),
     (F(*hs0),(794.2,666.7)),(F(*hs1),(873.3,626.7))],
 33:[(F(334,195),(731,342)),(F(854,195),(888,332.4)),(F(344.7,302),(735.6,374)),(F(841,302),(884,364)),(F(344.7,403.5),(736,405.6)),(F(841,403.5),(885,395)),(F(*s_tr),(1491,257)),(F(*s_bl),(656.9,890.5)),
     (F(*hs0),(1249,771)),(F(*hs1),(1391,760)),(F(2027.3,1802.6),(1239,798)),(F(2472.8,1802.6),(1366,788))],
}
out={}
for t,c in frames.items():
    obj=[a for a,b in c]; img=[b for a,b in c]
    best,res=scan(obj,img,fs=list(range(1500,14000,250)))
    rv,tv,K,rms,e,f=best
    print('t',t,'best f',f,'rms',round(rms,2),'max',round(float(e.max()),2),' rms@f:',[(a,round(b,2)) for a,b in res if a in (3000,5000,7250,9000,12000)])
    # 同时给 f=7172 的解
    rv2,tv2,K2,rms2,e2=solve(obj,img,7172.0)
    print('   at 7172 rms',round(rms2,2),'errs',np.round(e2,1).tolist())
    out[t]=dict(f=float(f),rvec=rv.ravel().tolist(),tvec=tv.ravel().tolist(),rms=rms, f_fixed=dict(f=7172.0,rvec=rv2.ravel().tolist(),tvec=tv2.ravel().tolist(),rms=rms2))
json.dump(out,open(SP+'/out/hold_cams.json','w'),indent=1)
print('--- residuals')
for t,c in frames.items():
    obj=np.array([a for a,b in c],float); img=np.array([b for a,b in c],float)
    rv,tv,K,rms,e=solve(obj,img,7172.0)
    p=proj(rv,tv,K,obj)
    R,_=cv2.Rodrigues(rv)
    print(t,'rms',round(rms,2),'Rzz',np.round(R[2],3))
    for a,b,q in zip(obj,img,p): print('   X%6.0f Y%6.0f  img(%.1f,%.1f) res(%.1f,%.1f)'%(a[0],a[1],b[0],b[1],q[0]-b[0],q[1]-b[1]))
