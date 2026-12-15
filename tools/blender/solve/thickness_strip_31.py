import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
from pnp import *
cams=json.load(open(PROJ+'/tools/blender/shots/holdout.json',encoding='utf-8'))
im=cv2.imread(SP+'/seq2/h31.png').astype(np.float32)
c=cams['31']; f=c['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float); rv=np.array(c['rvec']); tv=np.array(c['tvec'])
def pr(x,y,h): return proj(rv,tv,K,[(x,y,-h)])[0]
# 把"端面+正面左缘"校正成 (h, Y) 平面：端面的 h 轴是 0→150，再往右就是正面 (X>0)
# 这里按像素：沿行取样，x 相对 back 线的偏移 d
ys=np.arange(440,930)
dd=np.arange(-12,75,0.5)
back=[]
for y in ys:
    Ys=np.linspace(0,2000,801); P=np.array([pr(0,v,0) for v in Ys[::40]])
    xb=np.interp(y,P[:,1],P[:,0]); back.append(xb)
back=np.array(back)
G=im.mean(axis=2)
map_x=(back[:,None]+dd[None,:]).astype(np.float32); map_y=np.repeat(ys[:,None],len(dd),axis=1).astype(np.float32)
strip=cv2.remap(G,map_x,map_y,cv2.INTER_CUBIC)
# 分段中值，避开有字的行
prof=np.median(strip,axis=0)
print('d(px from predicted back line) : gray (median over rows 440-930)')
line=''
for d,v in zip(dd[::2],prof[::2]): line+='%5.0f:%5.1f '%(d,v)
print(line)
g=np.gradient(cv2.GaussianBlur(prof.reshape(1,-1).astype(np.float32),(0,0),1.0).ravel())
idx=np.argsort(-np.abs(g))[:0]
# 输出放大图：校正后的条带
vis=np.clip((strip-225)*255/20,0,255).astype(np.uint8)
vis=cv2.resize(vis,None,fx=6,fy=1,interpolation=cv2.INTER_NEAREST)
vis=cv2.cvtColor(vis,cv2.COLOR_GRAY2BGR)
for d,col in ((0,(0,0,255)),(19,(0,200,255)),(36.6,(0,255,0)),(13.2,(255,200,0))):
    x=int((d-dd[0])/0.5*6/2*2/2)
    x=int((d-dd[0])*12)
    cv2.line(vis,(x,0),(x,12),col,1)
cv2.imwrite(SP+'/out/t31_strip.jpg',vis[::1],[cv2.IMWRITE_JPEG_QUALITY,92])
print(vis.shape)
# 也按 Y 分三段算剖面
for a,b in ((440,560),(560,700),(700,930)):
    p=np.median(strip[a-440:b-440],axis=0)
    print('rows',a,b,' '.join('%d:%.1f'%(d,v) for d,v in zip(dd[24::4],p[24::4])))
