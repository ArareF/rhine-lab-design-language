# 把模型几何投到原片和渲染上：放大看一个齿到底由哪几个面组成。tooth.py 输出 z r k [图...]
import json, sys
import numpy as np, cv2
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
PL={(p['r'],p['k']):p for p in S['plates']}; PL[('pull',0)]=S['pulled']
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=92):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
def uv(r,k,x,y,h):
    p=PL[(r,k)]
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy'],-h+p['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
out,z,r,k=sys.argv[1],float(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4]); ims=sys.argv[5:]
pts=[uv(r,k,x,y,h) for x in (0,300) for y in (0,700) for h in (0,150)]
pts=np.array(pts); x0,y0=pts.min(axis=0)-20; x1,y1=pts.max(axis=0)+20; x0,y0,x1,y1=int(x0),int(y0),int(x1),int(y1)
print('crop',x0,y0,x1,y1)
LINES=[('end back',[(0,0,0),(0,700,0)],(0,255,255)),('seam',[(0,0,78),(0,700,78)],(255,255,0)),('end front',[(0,0,150),(0,700,150)],(0,255,0)),
       ('top back',[(0,0,0),(300,0,0)],(0,255,255)),('top seam',[(0,0,78),(300,0,78)],(255,255,0)),('top front',[(0,0,150),(300,0,150)],(0,255,0)),('top end',[(0,0,0),(0,0,150)],(255,0,255)),
       ('blk L',[(127,0,145),(127,117,145)],(0,0,255)),('blk R',[(277,0,145),(277,117,145)],(0,0,255)),('blk B',[(127,117,145),(277,117,145)],(0,0,255)),('blk topL',[(127,0,93),(127,0,145)],(0,0,255)),('blk topR',[(277,0,93),(277,0,145)],(0,0,255)),('blk topB',[(127,0,93),(277,0,93)],(0,0,255))]
rows=[]
for a in ims:
    im=cv2.resize(rd(a),(1920,1080),interpolation=cv2.INTER_CUBIC)
    c=cv2.resize(im[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC)
    d=c.copy()
    for n,(A,B),col in [(l[0],l[1],l[2]) for l in LINES]:
        ua=(uv(r,k,*A)-[x0,y0])*z; ub=(uv(r,k,*B)-[x0,y0])*z
        cv2.line(d,tuple(int(v) for v in ua),tuple(int(v) for v in ub),col,1,cv2.LINE_AA)
    rows.append(np.hstack([c,np.full((c.shape[0],6,3),40,np.uint8),d]))
wr(out,np.vstack(rows))
