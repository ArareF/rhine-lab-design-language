# 把版面数据画回校正图，分块放大检查
import sys,math
from enh import *
from tile import *
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import importlib, cassette_layout as L
importlib.reload(L)
def expand(path):
    out=[]
    for p in path:
        if p[0]=='arc':
            _,cx,cy,r,a0,a1=p
            for i in range(13):
                a=math.radians(a0+(a1-a0)*i/12)
                # 屏幕坐标：180→360 走下半圈
                out.append((cx+r*math.cos(a),cy-r*math.sin(a)))
        else: out.append(p)
    return out
def arc(c,r,a0,a1,n=48):
    return [(c[0]+r*math.cos(math.radians(a0+(a1-a0)*i/n)),c[1]-r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
def circle(c,r): return arc(c,r,0,360)
def items():
    I=[]
    red=(0,0,255);gr=(0,180,0);bl=(255,80,0);mg=(200,0,200);cy=(160,160,0);or_=(0,120,255)
    b=L.BLOCK; I.append(([(b['x0'],b['y0']),(b['x1'],b['y0']),(b['x1'],b['y1']),(b['x0'],b['y1']),(b['x0'],b['y0'])],mg))
    k=L.BLOCK_KEY; I.append(([(k['x0'],k['cy']-k['r'])]+arc((k['cx'],k['cy']),k['r'],90,-90,16)+[(k['x0'],k['cy']+k['r'])],mg))
    I.append((expand(L.PILL_SLOT),mg)); I.append((L.PATH_A,red))
    I.append((L.PANEL_OUTER+[L.PANEL_OUTER[0]],gr)); I.append((L.PANEL_INNER+[L.PANEL_INNER[0]],bl))
    for s in L.SCREWS:
        I.append((circle(s['collar'],s['collar_r']),cy)); I.append((circle(s['screw'],s['screw_r']),red))
    B=L.BOSS
    for r,a0,a1 in B['arcs']: I.append((arc(B['c'],r,a0,a1),red))
    for r in B['rings']: I.append((circle(B['c'],r),red))
    h=L.HATCH
    for i in range(h['n']):
        tx=h['top_x0']+i*h['pitch']; bx=h['bot_x0']+i*h['pitch']
        I.append(([(tx+h['bar_len'],h['top_y']),(tx,h['top_y']),(bx,h['bot_y'])],bl))
    for t in L.TICKS: I.append(([(t['x0'],t['y0']),(t['x1'],t['y0']),(t['x1'],t['y1']),(t['x0'],t['y1']),(t['x0'],t['y0'])],red))
    I.append((L.SLIDER+[L.SLIDER[0]],mg)); I.append((L.THIN_LINE,cy))
    a=L.LABEL; I.append(([(a['x0'],a['y0']),(a['x1'],a['y0']),(a['x1'],a['y1']),(a['x0'],a['y1']),(a['x0'],a['y0'])],bl))
    for f in L.FINS:
        I.append((f['wing']+[f['wing'][0]],red)); I.append((f['plate']+[f['plate'][0]],bl))
    for key,c in {'big':L.REEL_BIG,'small':L.REEL_SMALL}.items():
        for k2 in ('thin_inner','thin_outer'):
            I.append((circle(c[k2][:2],c[k2][2]),gr))
    T=L.TAPE
    for key in T: I.append((T[key],mg))
    for ch,y0,y1,x0,x1 in L.LETTERING['glyphs']:
        I.append(([(x0,y0),(x1,y0),(x1,y1),(x0,y1),(x0,y0)],cy))
    return I
def draw_all(o,x0,y0,zp):
    for pts,c in items():
        p=np.array([((a-x0)*zp,(b-y0)*zp) for a,b in pts],np.int32)
        cv2.polylines(o,[p.reshape(-1,1,2)],False,c,1,cv2.LINE_AA)
if __name__=='__main__':
    e=cv2.imread(SP+'/out/rect_b35_clahe.png')
    a=[int(v) for v in sys.argv[1:5]]; name=sys.argv[5]; w=int(sys.argv[6]) if len(sys.argv)>6 else 1400
    tile(e,*a,width=w,out=SP+'/out/'+name+'.jpg',overlay=draw_all)
