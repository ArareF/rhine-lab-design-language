# 用法：cmp.py <帧 27|28|31> <模型 png> <输出 jpg>：同尺度并排 + 打印量点
import cv2, numpy as np, os, json, sys
HERE=os.path.dirname(os.path.abspath(__file__)); SP = 'scratch'
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=90):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
H=json.load(open(r'.\tools\blender\shots\holdout.json',encoding='utf-8'))
FR={'27':os.path.join(SP,'frames','t27.jpg'),'28':os.path.join(SP,'frames','t28.jpg'),'31':r'.\reference\frames\pv_0031.png'}
PTS={'盖板右':(2740,1000,150),'盖板左下':(450,1500,150),'盖板右下':(1700,1800,150),'盖板上(实心)':(1500,120,150),'方块':(202,60,141),'标签':(640,350,150),'大环':(1665,1003,150),'大孔':(1245,1003,150),'小孔':(2171,670,150),'端·背壳':(0,1000,40),'端·盖板':(0,1000,115),'顶·背壳':(1500,0,40),'顶·盖板':(1500,0,115),'背景':(1500,-260,150)}
def proj(k,P):
    h=H[k]; f=h['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    p,_=cv2.projectPoints(np.array([[P[0],P[1],-P[2]]],float),np.array(h['rvec'],float),np.array(h['tvec'],float),K,None)
    return p[0,0]
def med(im,u,v,r=3):
    u,v=int(round(u)),int(round(v)); return np.median(im[v-r:v+r+1,u-r:u+r+1].reshape(-1,3),axis=0)[::-1]
k,mp,out=sys.argv[1:4]
o=rd(FR[k]); m=rd(mp)
for n,P in PTS.items():
    u,v=proj(k,P); r=2 if n[0] in '端顶' else 4
    a,b=med(o,u,v,r),med(m,u,v,r)
    print(f'{n:8s} 原片 ({a[0]:3.0f},{a[1]:3.0f},{a[2]:3.0f}) L{a.mean():5.1f} R-B{a[0]-a[2]:3.0f} | 模型 ({b[0]:3.0f},{b[1]:3.0f},{b[2]:3.0f}) L{b.mean():5.1f} R-B{b[0]-b[2]:3.0f} | dL {b.mean()-a.mean():+5.1f}')
uv=np.array([proj(k,p) for p in [(0,0,0),(3000,0,150),(3000,2000,150),(0,2000,0)]])
x0,y0=(uv.min(axis=0)-30).astype(int); x1,y1=(uv.max(axis=0)+30).astype(int)
x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,1920),min(y1,1080)
z=min(1.0,900/(y1-y0))
vis=np.hstack([cv2.resize(o[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_AREA),np.full((int((y1-y0)*z),6,3),40,np.uint8),cv2.resize(m[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_AREA)])
wr(out,vis)
