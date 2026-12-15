# 把模型线框按解出的机位投到留出帧
import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
import cassette_layout as L
from enh import clahe
from pnp import proj
cams=json.load(open(SP+'/out/hold_cams.json'))
yt=L.yt;T=L.T
def seg(pts,h): return [(p[0],yt(p[1]),-h) for p in pts]
def box(h):
    return [(0,0,-h),(3000,0,-h),(3000,2000,-h),(0,2000,-h),(0,0,-h)]
def lines():
    b=L.BLOCK
    out=[(box(0),(0,0,255)),(box(L.SEAM_H),(0,200,255)),(box(T),(0,255,0))]
    for x,y in ((0,0),(3000,0),(3000,2000),(0,2000)):
        out.append(([(x,y,0),(x,y,-T)],(255,0,255)))
    out.append((seg([(b['x0'],b['y0']),(b['x1'],b['y0']),(b['x1'],b['y1']),(b['x0'],b['y1']),(b['x0'],b['y0'])],T),(255,128,0)))
    out.append((seg(L.PATH_A,T),(120,120,255)))
    out.append((seg(L.PANEL_OUTER+[L.PANEL_OUTER[0]],T),(120,220,120)))
    out.append((seg(L.PANEL_INNER+[L.PANEL_INNER[0]],T),(220,120,120)))
    a=L.LABEL
    out.append((seg([(a['x0'],a['y0']),(a['x1'],a['y0']),(a['x1'],a['y1']),(a['x0'],a['y1']),(a['x0'],a['y0'])],T),(255,255,0)))
    th=np.linspace(0,2*np.pi,40)
    for s in L.SCREWS:
        c=s['screw']; out.append((seg([(c[0]+40*np.cos(t),c[1]+40*np.sin(t)) for t in th],T),(255,255,0)))
    # 卷盘的孔和外缘，来自 measure_reels.py 的圆心半径
    for c in ((1248.0,1006.0,297.0),(1248.0,1006.0,550.0),(2160.0,682.0,108.0),(2172.0,672.0,340.0)):
        out.append((seg([(c[0]+c[2]*np.cos(t),c[1]+c[2]*np.sin(t)) for t in np.linspace(0,2*np.pi,80)],110),(0,160,255)))
    return out
for t in ('27','28','33'):
    c=cams[t]['f_fixed']; f=c['f']
    K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    rv,tv=np.array(c['rvec']),np.array(c['tvec'])
    im=cv2.imread(SP+'/seq2/h%s.png'%t)
    o=clahe(im,clip=2.5,grid=8)
    for pts,col in lines():
        p=proj(rv,tv,K,pts).astype(np.int32)
        cv2.polylines(o,[p.reshape(-1,1,2)],False,col,1,cv2.LINE_AA)
    cv2.imwrite(SP+'/out/ovh%s.jpg'%t,o,[cv2.IMWRITE_JPEG_QUALITY,88])
