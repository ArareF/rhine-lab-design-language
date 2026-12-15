import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
import cassette_layout as L
from pnp import *
from enh import clahe
yt=L.yt; T=L.T
H=L.HATCH
s_tr=L.SCREWS[0]['screw']; s_bl=L.SCREWS[1]['screw']
def F(x,y,h=T): return (x,yt(y),-h)
pts=[(F(334,195),(486.5,414.7)),(F(854,195),(580,377)),(F(854,419),(580.5,440)),(F(334,419),(488.3,478.3)),
     (F(344.7,302),(489.5,443.3)),(F(841,302),(579.2,407.5)),
     (F(*s_tr),(924.7,207.8)),(F(*s_bl),(446.9,936.9)),
     (F(H['top_x0'],H['top_y']),(795,710.7)),(F(H['top_x0']+10*H['pitch'],H['top_y']),(875,671.4))]
obj=[a for a,b in pts]; img=[b for a,b in pts]
best,res=scan(obj,img,fs=list(range(1500,14000,250)))
print('best f',best[5],'rms',round(best[3],2),[(a,round(b,2)) for a,b in res if a in (3000,5000,7250,9000,12000)])
rv,tv,K,rms,e=solve(obj,img,7172.0)
print('@7172 rms',round(rms,2),'errs',np.round(e,1).tolist())
R,_=cv2.Rodrigues(rv); print('R',np.round(R,3).tolist(),'t',np.round(tv.ravel(),0).tolist())
out=json.load(open(PROJ+'/tools/blender/shots/holdout.json',encoding='utf-8'))
out['31']=dict(f_px=7172.0,rvec=rv.ravel().tolist(),tvec=tv.ravel().tolist(),rms=rms)
json.dump(out,open(PROJ+'/tools/blender/shots/holdout.json','w',encoding='utf-8'),indent=1)
# 预测端面上的线（盒面 x=0）：h=0 背、h=78 接缝、h=150 正面；P0-D 假设 T=96.6（从正面往后量）
def pr(x,y,h): return proj(rv,tv,K,[(x,y,-h)])[0]
for Y in (0,600,1000,1400,2000):
    print('Y',Y,'back',np.round(pr(0,Y,0),1),'seam',np.round(pr(0,Y,78),1),'front',np.round(pr(0,Y,150),1),'P0-D back',np.round(pr(0,Y,150-96.6),1))
im=cv2.imread(SP+'/seq2/h31.png')
g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(np.float32)
# 剖面：P0-D 量的三行 y=450,600,750
print('profiles')
for y in (450,600,750):
    # 找盒面 x=0 在这一行的预测位置
    # 解 Y 使投影 y 等于行
    def xs(h):
        Ys=np.linspace(0,2000,401); P=np.array([pr(0,v,h) for v in Ys]); i=np.argmin(np.abs(P[:,1]-y)); return P[i,0]
    xb,xse,xf,xp=xs(0),xs(78),xs(150),xs(150-96.6)
    x0=int(xb-14); x1=int(xf+14)
    row=cv2.GaussianBlur(g[y-3:y+4,x0:x1].mean(axis=0).reshape(1,-1),(0,0),0.8).ravel()
    grad=np.diff(row)
    print('y',y,'pred back %.1f seam %.1f front %.1f | P0-D back %.1f'%(xb,xse,xf,xp))
    print('  x    ',' '.join('%4d'%v for v in range(x0,x1,2)))
    print('  gray ',' '.join('%4d'%v for v in row[::2]))
json.dump(dict(rv=rv.ravel().tolist(),tv=tv.ravel().tolist()),open(SP+'/out/cam31.json','w'))
