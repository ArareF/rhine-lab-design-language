# 按原片校正阵列每块盒子的位置（只动 dy、dz，dx 是排距）。
# 用法：align_plates.py 原片 模型图 输入json 输出json [--apply]
# 每块取近端（齿顶 + 方块）的窗口，边缘图做 NCC；像素偏移换算成 dy、dz。dz 按 "每排常数 + 全局斜率"（即盒距误差）拟合，dy 按块记。
import json, sys
import numpy as np, cv2
op,mp,inj,outj=sys.argv[1:5]
S=json.load(open(inj,encoding='utf-8'))
PL={(p['r'],p['k']):p for p in S['plates']}
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
rv,tv=np.array(S['rvec'],float),np.array(S['tvec'],float)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def uvp(p,x,y,h,ddy=0.0,ddz=0.0):
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy']+ddy,-h+p['dz']+ddz]],float),rv,tv,K,None)
    return q[0,0]
o=rd(op); m=cv2.resize(rd(mp),(1920,1080),interpolation=cv2.INTER_CUBIC)
def edge(im):
    g=cv2.GaussianBlur(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(np.float32),(0,0),1.0)
    return cv2.magnitude(cv2.Sobel(g,cv2.CV_32F,1,0),cv2.Sobel(g,cv2.CV_32F,0,1))
eo,em=edge(o),edge(m)
# UI 文字和黑点在原片边缘图里很强，掩掉
ui=np.zeros(eo.shape,bool)
for (x0,y0,x1,y1) in [(40,100,340,240),(690,520,1100,660),(1330,590,1560,640),(0,0,0,0),(480,1030,720,1060),(1560,990,1860,1010),(40,500,60,520),(40,590,60,610),(460,590,480,610),(980,490,1000,510),(980,590,1000,610),(1350,490,1370,510),(1350,590,1370,610),(960,620,1920,640)]:
    ui[y0:y1,x0:x1]=True
eo[ui]=0
R=20
_pd=S['pulled']
PULL=np.array([uvp(_pd,x,y,h) for x,y,h in [(0,0,0),(3000,0,0),(3000,0,150),(3000,700,150),(0,2000,150),(0,2000,0)]],np.float32)
print('pulled polygon',PULL.round().tolist())
out=[]
for key,p in PL.items():
    r,k=key
    if r not in (-1,0,1,2): continue
    pts=np.array([uvp(p,x,y,h) for x in (-30,330) for y in (-20,170) for h in (-20,170)])
    x0,y0=pts.min(axis=0).astype(int); x1,y1=pts.max(axis=0).astype(int)
    if x0-R<0 or y0-R<0 or x1+R>=1920 or y1+R>=1080: continue
    # 抽出盒挡住的、和抽出盒重叠的不要
    cu,cv_=(x0+x1)/2,(y0+y1)/2
    # 只有比抽出盒远的盒子才可能被它挡住：r<=0，或 r=1 且 k<0；r=1、k>0 和 r=2 在它前面
    if (r<=0 or (r==1 and k<0)) and cv2.pointPolygonTest(PULL,(float(cu),float(cv_)),True)>-30: continue
    t=em[y0:y1,x0:x1]
    if t.std()<2.5: continue
    s=eo[y0-R:y1+R,x0-R:x1+R]
    res=cv2.matchTemplate(s,t,cv2.TM_CCOEFF_NORMED)
    _,mx,_,loc=cv2.minMaxLoc(res)
    du,dv=loc[0]-R,loc[1]-R
    if mx<0.42 or abs(du)>=R-1 or abs(dv)>=R-1: continue
    # 亚像素
    if 0<loc[0]<res.shape[1]-1:
        a,b,c=res[loc[1],loc[0]-1],res[loc[1],loc[0]],res[loc[1],loc[0]+1]; du+=0.5*(a-c)/(a-2*b+c+1e-9)
    if 0<loc[1]<res.shape[0]-1:
        a,b,c=res[loc[1]-1,loc[0]],res[loc[1],loc[0]],res[loc[1]+1,loc[0]]; dv+=0.5*(a-c)/(a-2*b+c+1e-9)
    c=uvp(p,0,0,75)
    Jy=(uvp(p,0,0,75,ddy=10)-c)/10; Jz=(uvp(p,0,0,75,ddz=10)-c)/10
    J=np.stack([Jy,Jz],axis=1)
    dyz=np.linalg.solve(J,np.array([du,dv]))
    out.append(dict(r=r,k=k,du=float(du),dv=float(dv),ddy=float(dyz[0]),ddz=float(dyz[1]),c=float(mx)))
out.sort(key=lambda a:(a['r'],a['k']))
print('远端窗口（x 2700..3040）：du dv corr')
for key,p in sorted(PL.items()):
    r,k=key
    if r not in (0,1,2): continue
    pts=np.array([uvp(p,x,y,h) for x in (2720,3040) for y in (-30,170) for h in (-20,170)])
    x0,y0=pts.min(axis=0).astype(int); x1,y1=pts.max(axis=0).astype(int)
    if x0-R<0 or y0-R<0 or x1+R>=1920 or y1+R>=1080: continue
    t=em[y0:y1,x0:x1]
    if t.std()<2.0: continue
    s_=eo[y0-R:y1+R,x0-R:x1+R]
    res=cv2.matchTemplate(s_,t,cv2.TM_CCOEFF_NORMED)
    _,mx,_,loc=cv2.minMaxLoc(res)
    if mx<0.4 or abs(loc[0]-R)>=R-1 or abs(loc[1]-R)>=R-1: continue
    print('  far r%d k%3d (%4d,%4d) du%+3d dv%+3d .%02d'%(r,k,(x0+x1)//2,(y0+y1)//2,loc[0]-R,loc[1]-R,int(mx*100)))
for a in out:
    print('r%2d k%3d du%+6.1f dv%+6.1f  ddy%+6.1f ddz%+6.1f  corr .%02d'%(a['r'],a['k'],a['du'],a['dv'],a['ddy'],a['ddz'],int(a['c']*100)))
A=np.array([[a['r'],a['k'],a['ddy'],a['ddz'],a['c']] for a in out])
print('n',len(A),'|du| med',np.median(np.abs([a['du'] for a in out])),'|dv| med',np.median(np.abs([a['dv'] for a in out])))
# dz：每排常数 + 全局斜率，IRLS
rows=sorted(set(A[:,0]))
X=np.zeros((len(A),len(rows)+1)); 
for i,a in enumerate(A):
    X[i,rows.index(a[0])]=1; X[i,-1]=a[1]
w=np.ones(len(A)); y=A[:,3]
for _ in range(12):
    beta=np.linalg.lstsq(X*w[:,None],y*w,rcond=None)[0]
    res_=y-X@beta; s_=max(np.median(np.abs(res_))*1.48,1.0); w=np.sqrt(1/np.maximum(1,np.abs(res_)/(1.5*s_)))
print('ddz 每排',{int(r):round(float(beta[i]),1) for i,r in enumerate(rows)},'每 k 斜率',round(float(beta[-1]),3),'残差',round(float(np.sqrt((res_**2).mean())),1))
# dy：每排每侧 常数 + 斜率，再加可靠的逐块残差
dyfit={}
for r in rows:
    for side in (-1,1):
        sel=(A[:,0]==r)&(np.sign(A[:,1])==side)
        if sel.sum()>=3:
            Xs=np.stack([np.ones(sel.sum()),np.abs(A[sel,1])],axis=1); w=np.ones(sel.sum()); yy=A[sel,2]
            for _ in range(12):
                b=np.linalg.lstsq(Xs*w[:,None],yy*w,rcond=None)[0]; rs=yy-Xs@b; s_=max(np.median(np.abs(rs))*1.48,1.0); w=np.sqrt(1/np.maximum(1,np.abs(rs)/(1.5*s_)))
            dyfit[(int(r),side)]=b
            print('ddy r%d side%+d 常数 %.1f 斜率 %.2f 残差 %.1f n %d'%(r,side,b[0],b[1],np.sqrt((rs**2).mean()),sel.sum()))
if '--apply' in sys.argv:
    meas={(a['r'],a['k']):a for a in out}
    gain=1.0
    for p in S['plates']:
        r,k=p['r'],p['k']
        rr=min(rows,key=lambda q:abs(q-r))
        p['dz']+=gain*(beta[rows.index(rr)]+beta[-1]*k)
        side=1 if k>=0 else -1
        fit=dyfit.get((int(rr),side),dyfit.get((int(rr),-side)))
        v=fit[0]+fit[1]*abs(k) if fit is not None else 0.0
        a=meas.get((r,k))
        if a and a['c']>=0.55 and abs(a['ddy']-v)<25: v=a['ddy']
        p['dy']+=gain*v
    S['pitch']=S['pitch']-float(beta[-1])
    json.dump(S,open(outj,'w',encoding='utf-8'),ensure_ascii=False,indent=1)
    print('wrote',outj,'pitch',S['pitch'])
