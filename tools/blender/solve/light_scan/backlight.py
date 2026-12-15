# 量原片和模型：同一零件在各帧的颜色、黄度（R-B）；看透光板 vs 不透明件的明暗关系
import cv2, numpy as np, os, json
HERE=os.path.dirname(os.path.abspath(__file__)); SP=os.path.dirname(HERE)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
H=json.load(open(r'.\tools\blender\shots\holdout.json',encoding='utf-8'))
print('holdout keys',list(H.keys()),list(H['27'].keys()))
PTS={'盖板·上部空白':(1500,120,150),'盖板·右侧空白':(2700,1000,150),'盖板·左下空白':(450,1500,150),'方块前脸':(202,60,141),'标签空白':(640,350,150),'大盘环上(剪影)':(1245+420,1003,150),'大盘孔中心':(1245,1003,150),'小盘环上(剪影)':(2171+280,670,150),'左边距':(100,500,150)}
def proj(k,P):
    h=H[k]; f=h['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    p,_=cv2.projectPoints(np.array([[P[0],P[1],-P[2]]],float),np.array(h['rvec'],float),np.array(h['tvec'],float),K,None)
    return p[0,0]
def med(im,u,v,r=4):
    u,v=int(round(u)),int(round(v))
    if not(r<=u<im.shape[1]-r and r<=v<im.shape[0]-r): return None
    return np.median(im[v-r:v+r+1,u-r:u+r+1].reshape(-1,3),axis=0)[::-1]
for k,fn in (('27','t27.jpg'),('28','t28.jpg')):
    im=rd(os.path.join(SP,'frames',fn))
    print('--- 原片',k,'s')
    for n,P in PTS.items():
        u,v=proj(k,P); c=med(im,u,v)
        print(f'{n:14s} px=({u:6.1f},{v:6.1f}) ', None if c is None else f'RGB={tuple(int(x) for x in c)} 亮度={c.mean():5.1f} R-B={int(c[0]-c[2])}')
# 00:26（点位取自解算用的像素坐标和 sbs26 量区）
o=rd(os.path.join(SP,'frames','t26.jpg')); m=rd(os.path.join(HERE,'render','shot26.png'))
print('--- 00:26 原片 / 模型')
for n,(x0,y0,x1,y1) in {'抽出盒板面':(620,180,860,230),'抽出盒端面':(505,330,520,520),'抽出盒方块前脸':(558,290,574,316),'抽出盒标签空白':(628,352,640,362),'阵列深处板面':(1100,740,1300,760),'阵列方块前脸':(1053,630,1066,655),'背景':(40,300,200,380)}.items():
    a=np.median(o[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]; b=np.median(m[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]
    print(f'{n:12s} 原片 {tuple(int(x) for x in a)} R-B={int(a[0]-a[2]):3d} | 模型 {tuple(int(x) for x in b)} R-B={int(b[0]-b[2]):3d}')
