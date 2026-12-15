# 主会话复核：33s/35s 校正到盒面后，比较卷盘相对盒面特征的视差。盒面特征当对照，扣掉位姿误差
import cv2, numpy as np, os, json
HERE=os.path.dirname(os.path.abspath(__file__))
SP=r'scratch'
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=88):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
H=json.load(open(r'.\tools\blender\shots\holdout.json',encoding='utf-8'))
F={'33':rd(os.path.join(SP,'frames','f33.jpg')),'35':rd(os.path.join(SP,'frames','f35.jpg'))}
print({k:v.shape for k,v in F.items()})
def proj(k,pts):
    h=H[k]; f=h['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    p,_=cv2.projectPoints(np.array([[x,y,-z] for x,y,z in pts],float),np.array(h['rvec'],float),np.array(h['tvec'],float),K,None)
    return p.reshape(-1,2)
Z=1.0
def hom(k,hp=150):
    src=proj(k,[(0,0,hp),(3000,0,hp),(3000,2000,hp),(0,2000,hp)]).astype(np.float32)
    dst=np.float32([[0,0],[3000*Z,0],[3000*Z,2000*Z],[0,2000*Z]])
    return cv2.getPerspectiveTransform(src,dst)
M={k:hom(k) for k in F}
R={k:cv2.warpPerspective(F[k],M[k],(int(3000*Z),int(2000*Z)),flags=cv2.INTER_CUBIC) for k in F}
wr(os.path.join(HERE,'rect33_35.jpg'),cv2.resize(np.hstack([R['33'],R['35']]),None,fx=0.25,fy=0.25,interpolation=cv2.INTER_AREA))
G={k:cv2.cvtColor(R[k],cv2.COLOR_BGR2GRAY).astype(np.float32) for k in R}
def dog(g,s1=2.5,s2=14): return cv2.GaussianBlur(g,(0,0),s1)-cv2.GaussianBlur(g,(0,0),s2)
PAD=120
D={k:cv2.copyMakeBorder(dog(G[k]),PAD,PAD,PAD,PAD,cv2.BORDER_REPLICATE) for k in G}
def pred(x,y):
    out={}
    for hp in (150,128,103,78,60,50,40,30,20):
        s=[]
        for k in ('33','35'):
            uv=proj(k,[(x,y,hp)]).reshape(1,1,2).astype(np.float32)
            s.append(cv2.perspectiveTransform(uv,M[k])[0,0]/Z)
        out[hp]=(round(float(s[0][0]-s[1][0]),1),round(float(s[0][1]-s[1][1]),1))
    return out
def match(box,search=70):
    x0,y0,x1,y1=[int(v*Z)+PAD for v in box]
    t=D['35'][y0:y1,x0:x1]
    s=int(search*Z)
    w=D['33'][y0-s:y1+s,x0-s:x1+s]
    r=cv2.matchTemplate(w,t,cv2.TM_CCOEFF_NORMED)
    _,mx,_,loc=cv2.minMaxLoc(r)
    # 亚像素
    i,j=loc[1],loc[0]
    def sub(a,b,c): return 0.0 if abs(a-2*b+c)<1e-6 else 0.5*(a-c)/(a-2*b+c)
    dy=sub(r[i-1,j],r[i,j],r[i+1,j]) if 0<i<r.shape[0]-1 else 0
    dx=sub(r[i,j-1],r[i,j],r[i,j+1]) if 0<j<r.shape[1]-1 else 0
    return (j+dx-s)/Z,(i+dy-s)/Z,mx
W={ '对照·标签':(400,240,880,560,'c'),
    '对照·上沿折线':(950,30,1900,200,'c'),
    '对照·内面板上线':(1950,140,2750,260,'c'),
    '对照·右列':(2650,500,2950,1400,'c'),
    '对照·下沿':(700,1780,1950,1950,'c'),
    '对照·斜线条':(1950,1620,2560,1800,'c'),
    '对照·浮雕字':(50,850,260,1750,'c'),
    '小盘':(1830,330,2510,1010,'r'),
    '小盘·上半':(1830,330,2510,670,'r'),
    '大盘·上半':(700,420,1800,1000,'r'),
    '大盘·左半':(700,450,1250,1500,'r'),
    '大盘·全':(700,450,1800,1560,'r'),
    '折纸件':(450,700,720,1260,'r')}
ctrl=[]
for n,(a,b,c,d,t) in W.items():
    dx,dy,ncc=match((a,b,c,d))
    print(f'{n:10s} shift=({dx:6.1f},{dy:6.1f}) NCC={ncc:.2f}')
    if t=='c' and ncc>0.5: ctrl.append((n,(a+c)/2,(b+d)/2,dx,dy,ncc))
print('预测(大盘中心处)',pred(1245,1003))
print('预测(小盘中心处)',pred(2171,670))
print('盒面 h=150 的预测是 0；对照窗口实测即位姿误差')
if ctrl:
    A=np.array([[1,c[1]/3000,c[2]/2000] for c in ctrl]); W_=np.diag([c[5] for c in ctrl])
    bx=np.linalg.lstsq(W_@A,W_@np.array([c[3] for c in ctrl]),rcond=None)[0]; by=np.linalg.lstsq(W_@A,W_@np.array([c[4] for c in ctrl]),rcond=None)[0]
    print('对照拟合误差场 dx=%.1f%+.1f*x%+.1f*y  dy=%.1f%+.1f*x%+.1f*y'%(*bx,*by))
    print('对照残差',[ (c[0],round(c[3]-float(A[i]@bx),1),round(c[4]-float(A[i]@by),1)) for i,c in enumerate(ctrl)])
    for n,(a,b,c,d,t) in W.items():
        if t!='r': continue
        dx,dy,ncc=match((a,b,c,d)); cx,cy=(a+c)/2,(b+d)/2
        v=np.array([1,cx/3000,cy/2000]); ex=float(v@bx); ey=float(v@by)
        p=pred(cx,cy)
        hs=sorted(p); xs=[p[h][0] for h in hs]
        est=np.interp(dx-ex,xs,hs)
        print(f'{n:8s} 扣对照后 ({dx-ex:6.1f},{dy-ey:6.1f}) NCC={ncc:.2f}  → x 视差对应 h≈{est:.0f}（未算折射），未扣对照 h≈{np.interp(dx,xs,hs):.0f}')
