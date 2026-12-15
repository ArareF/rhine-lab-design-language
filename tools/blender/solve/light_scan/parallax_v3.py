# 磨砂态卷盘剪影在盖板平面上的位置：原片 vs 模型。剪影相对真实圆心的偏移 = 视差（看穿）+ 光方向（阴影落在盖板上）
import cv2, numpy as np, os, json
from scipy.optimize import minimize
HERE=os.path.dirname(os.path.abspath(__file__)); SP = 'scratch'; import sys
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=90):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
H=json.load(open(r'.\tools\blender\shots\holdout.json',encoding='utf-8'))
FR={'27':rd(os.path.join(SP,'frames','t27.jpg')),'28':rd(os.path.join(SP,'frames','t28.jpg')),'31':rd(r'.\reference\frames\pv_0031.png')}
def proj(k,pts):
    h=H[k]; f=h['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    p,_=cv2.projectPoints(np.array([[x,y,-z] for x,y,z in pts],float),np.array(h['rvec'],float),np.array(h['tvec'],float),K,None)
    return p.reshape(-1,2)
Z=0.5 # px per PC
def rect(k,im,hp=150):
    src=proj(k,[(0,0,hp),(3000,0,hp),(3000,2000,hp),(0,2000,hp)]).astype(np.float32)
    dst=np.float32([[0,0],[3000*Z,0],[3000*Z,2000*Z],[0,2000*Z]])
    M=cv2.getPerspectiveTransform(src,dst)
    return cv2.warpPerspective(im,M,(int(3000*Z),int(2000*Z)),flags=cv2.INTER_LINEAR),M
REELS={'big':((1245,1003),(330,520,200)),'small':((2171,670),(120,330,110))}
def fit_center(g,c0,r0,r1,search):
    # 径向对称：极坐标展开后，每个半径的方差之和最小
    def cost(p):
        cx,cy=p
        rr=np.linspace(r0,r1,48)*Z; aa=np.radians(np.arange(0,360,6))
        R,A=np.meshgrid(rr,aa,indexing='ij')
        X=(cx*Z+R*np.cos(A)).astype(np.float32); Y=(cy*Z+R*np.sin(A)).astype(np.float32)
        v=cv2.remap(g,X,Y,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
        return float(np.mean(np.var(v,axis=1)))
    best=None
    for dx in np.arange(-search,search+1,20):
        for dy in np.arange(-search,search+1,20):
            c=cost((c0[0]+dx,c0[1]+dy))
            if best is None or c<best[0]: best=(c,c0[0]+dx,c0[1]+dy)
    res=minimize(cost,(best[1],best[2]),method='Nelder-Mead',options=dict(xatol=0.5,fatol=1e-4,initial_simplex=[(best[1],best[2]),(best[1]+15,best[2]),(best[1],best[2]+15)]))
    return res.x,res.fun
out=[]
for k,mpath in [('28','render/c28.png'),('28','render/f28.png'),('28','render/b28.png')]:
    print('MODEL',mpath)
    C=-cv2.Rodrigues(np.array(H[k]['rvec'],float))[0].T@np.array(H[k]['tvec'],float)
    print(f'=== {k}s 相机位置(PC): x={C[0]:.0f} y={C[1]:.0f} h={-C[2]:.0f}')
    o,M=rect(k,FR[k]); m,_=rect(k,rd(os.path.join(HERE,mpath)))
    go=cv2.GaussianBlur(cv2.cvtColor(o,cv2.COLOR_BGR2GRAY).astype(np.float32),(0,0),4); gm=cv2.GaussianBlur(cv2.cvtColor(m,cv2.COLOR_BGR2GRAY).astype(np.float32),(0,0),4)
    out.append(np.hstack([o,m]))
    for nm,(c0,(r0,r1,s)) in REELS.items():
        ca,fa=fit_center(go,c0,r0,r1,s); cb,fb=fit_center(gm,c0,r0,r1,s)
        # 纯视差：把真实圆心放到不同高度 h，投到图上，再映射回 h=150 平面
        ph={}
        for hp in (128,110,100,78,40,0):
            uv=proj(k,[(c0[0],c0[1],hp)]).reshape(1,1,2).astype(np.float32)
            q=cv2.perspectiveTransform(uv,M)[0,0]/Z
            ph[hp]=(round(float(q[0]-c0[0]),1),round(float(q[1]-c0[1]),1))
        print(f'{nm:5s} 真实圆心{c0}  原片偏移 dx={ca[0]-c0[0]:6.1f} dy={ca[1]-c0[1]:6.1f} (残差{fa:5.2f}) | 模型偏移 dx={cb[0]-c0[0]:6.1f} dy={cb[1]-c0[1]:6.1f} (残差{fb:5.2f}) | 原片-模型 ({ca[0]-cb[0]:.1f},{ca[1]-cb[1]:.1f})')
        print('      纯视差偏移(按高度h):',ph)

