# 端面沿 y 的剖面（h=100 的基底和 h=57 的亮条）：L/R-B。yprof.py 图...
import json, sys
import numpy as np, cv2
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
PL={(p['r'],p['k']):p for p in S['plates']}
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def uv(r,k,x,y,h):
    p=PL[(r,k)]
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy'],-h+p['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
files=sys.argv[1:]
ims=[cv2.resize(rd(f),(1920,1080),interpolation=cv2.INTER_CUBIC).astype(np.float32) for f in files]
YS=list(range(40,800,60))
print('y        '+' '.join('%6d'%y for y in YS))
for hh in (100,57):
  for k in (-4,-2,1,2,3,5,8,10,12):
    for f,im in zip(files,ims):
        row=[]
        for y in YS:
            vals=[]
            for h in (hh-8,hh,hh+8):
                u,v=uv(1,k,0,y,h)
                vals.append(cv2.getRectSubPix(im,(3,3),(float(u),float(v))).reshape(-1,3).mean(axis=0)[::-1])
            c=np.median(vals,axis=0); row.append('%3d/%2d'%(c.mean(),c[0]-c[2]))
        print('h%3d k%2d '%(hh,k)+' '.join(row)+'  '+f[-10:-4])
