import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
import cassette_layout as L
from pnp import *
cams=json.load(open(SP+'/out/hold_cams.json'))
# 35s：校正矩阵的逆给出盒面 → 像素，取网格点解 PnP
R2=np.load(SP+'/out/R2.npy'); Ri=np.linalg.inv(R2)
PAD=100;PW=2522;PH=1681
obj=[];img=[]
for x in np.linspace(100,2900,8):
    for y in np.linspace(100,1900,6):
        cx=PAD+x*PW/3000; cy=PAD+y*PH/2000
        p=cv2.perspectiveTransform(np.float32([[[cx,cy]]]),Ri)[0,0]
        obj.append((x,L.yt(y),-L.T)); img.append((float(p[0]),float(p[1])))
best,res=scan(obj,img,fs=list(range(1500,14000,250)))
print('35s best f',best[5],'rms',round(best[3],3),[(a,round(b,2)) for a,b in res if a in (3000,5000,7250,9000,12000)])
rv,tv,K,rms,e=solve(obj,img,7172.0)
print('35s @7172 rms',round(rms,3))
out={}
for t in ('27','28','33'):
    c=cams[t]['f_fixed']; out[t]=dict(f_px=c['f'],rvec=c['rvec'],tvec=c['tvec'],rms=c['rms'])
out['35']=dict(f_px=7172.0,rvec=rv.ravel().tolist(),tvec=tv.ravel().tolist(),rms=rms)
json.dump(out,open(PROJ+'/tools/blender/shots/holdout.json','w'),indent=1)
