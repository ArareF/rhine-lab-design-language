# P0 厚度复核：只用盒面（正面）上的点解留出帧机位，再看盒背轮廓线、接缝线落在哪。
# 盒厚假设：T=150（本次解算）和 P0-D 的 0.161 单位（=96.6 PC，从正面往后量）。
import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
from pnp import proj
from enh import clahe
def imw(p,im,q=90):
    ok,buf=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(buf.tobytes())
cams=json.load(open(PROJ+'/tools/blender/shots/holdout.json',encoding='utf-8'))
T=150.0;SEAM=78.0;P0D=96.6
def setup(t):
    c=cams[t]; f=c['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    rv,tv=np.array(c['rvec']),np.array(c['tvec'])
    return lambda x,y,h: proj(rv,tv,K,[(x,y,-h)])[0]
def analyse(t,rows):
    pr=setup(t)
    im=cv2.imread(SP+'/seq2/h%s.png'%t).astype(np.float32)
    G=im.mean(axis=2)
    ys=np.arange(*rows)
    Yv=np.linspace(0,2000,51)
    P0=np.array([pr(0,v,0) for v in Yv]); Pf=np.array([pr(0,v,T) for v in Yv])
    xb=np.interp(ys,P0[:,1],P0[:,0]); xf=np.interp(ys,Pf[:,1],Pf[:,0])
    pxpc=np.median(xf-xb)/T
    dd=np.arange(-14,70,0.25)
    mx=(xb[:,None]+dd[None,:]).astype(np.float32); my=np.repeat(ys[:,None],len(dd),axis=1).astype(np.float32)
    strip=cv2.remap(G,mx,my,cv2.INTER_CUBIC)
    prof=np.median(strip,axis=0)
    sm=cv2.GaussianBlur(prof.reshape(1,-1).astype(np.float32),(0,0),2.0).ravel()
    g=np.gradient(sm)/0.25
    # 轮廓：d<8 内的最大梯度；接缝：d 在 [8, 30] 里最负的梯度；正面边：d 在 [24,50] 里最负的梯度
    def peak(a,b,sign):
        m=(dd>=a)&(dd<=b); i=np.argmax(sign*g[m]); return dd[m][i],g[m][i]
    s=peak(-12,8,1 if prof[np.searchsorted(dd,4)]>prof[np.searchsorted(dd,-10)] else -1)
    return dict(pxpc=pxpc,prof=prof,dd=dd,sil=s[0],sil_g=s[1],g=g,strip=strip,ys=ys,pr=pr)
out={}
for t,rows in (('31',(440,930)),('28',(440,880))):
    r=analyse(t,rows)
    Tsil=T-r['sil']/r['pxpc']
    out[t]=r
    m=(r['dd']>r['sil']+10)&(r['dd']<r['sil']+24)
    seam=r['dd'][m][np.argmin(r['g'][m])]
    w=T*r['pxpc']
    m2=(r['dd']>r['sil']+w-6)&(r['dd']<r['sil']+w+6)
    fr=r['dd'][m2][np.argmin(r['g'][m2])]
    print('t=%ss  1PC=%.3fpx  T=150 应宽 %.1fpx；0.161 单位应宽 %.1fpx'%(t,r['pxpc'],w,P0D*r['pxpc']))
    print('   轮廓相对 T=150 背线 %+.1fpx（若 T=96.6 则差 %+.1fpx） 由轮廓反解 T=%.0f'%(r['sil'],r['sil']-(T-P0D)*r['pxpc'],Tsil))
    print('   轮廓→接缝 %.1fpx (=%.0f PC)；轮廓→正面边 %.1fpx (=%.0f PC)'%(seam-r['sil'],(seam-r['sil'])/r['pxpc'],fr-r['sil'],(fr-r['sil'])/r['pxpc']))
# 出图
t='31'; r=out[t]; pr=r['pr']
im=cv2.imread(SP+'/seq2/h31.png')
e=clahe(im,clip=2.2,grid=8)
def draw(o,x0,y0,z,thick=1):
    def L(pts,col):
        p=np.array([((a-x0)*z,(b-y0)*z) for a,b in pts],np.int32)
        cv2.polylines(o,[p.reshape(-1,1,2)],False,col,thick,cv2.LINE_AA)
    Y=[0,2000]
    L([pr(0,y,0) for y in Y],(0,0,255)); L([pr(0,y,SEAM) for y in Y],(0,200,255)); L([pr(0,y,T) for y in Y],(0,200,0)); L([pr(0,y,T-P0D) for y in Y],(255,160,0))
    L([pr(0,0,0),pr(3000,0,0)],(0,0,255)); L([pr(0,0,T),pr(3000,0,T)],(0,200,0)); L([pr(0,2000,T),pr(3000,2000,T)],(0,200,0)); L([pr(3000,0,T),pr(3000,2000,T)],(0,200,0)); L([pr(0,2000,0),pr(0,2000,T)],(255,0,255))
    L([pr(0,0,0),pr(0,0,T)],(255,0,255))
full=e.copy(); draw(full,0,0,1)
def zoom(x,y,w,h,z):
    c=cv2.resize(e[y:y+h,x:x+w],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC); draw(c,x,y,z); return c
a=zoom(370,360,110,90,5); b=zoom(380,880,110,100,5); c=zoom(375,600,80,60,5)
cv2.putText(a,'top-left corner',(6,16),cv2.FONT_HERSHEY_SIMPLEX,0.5,(0,0,0),1,cv2.LINE_AA)
cv2.putText(b,'bottom-left corner',(6,16),cv2.FONT_HERSHEY_SIMPLEX,0.5,(0,0,0),1,cv2.LINE_AA)
# 剖面曲线
W=550;H=300
pl=np.full((H,W,3),255,np.uint8)
dd=r['dd'];prof=r['prof']
xs=lambda d:int((d+14)/84*W)
ys=lambda v:int(H-(v-215)/30*H)
for i in range(len(dd)-1):
    cv2.line(pl,(xs(dd[i]),ys(prof[i])),(xs(dd[i+1]),ys(prof[i+1])),(40,40,40),1,cv2.LINE_AA)
for d,col,t_ in ((0,(0,0,255),'back T=150'),(SEAM*r['pxpc'],(0,200,255),'seam'),(T*r['pxpc'],(0,200,0),'front'),((T-P0D)*r['pxpc'],(255,160,0),'P0-D back')):
    cv2.line(pl,(xs(d),0),(xs(d),H),col,1); cv2.putText(pl,t_,(xs(d)+2,14+int(d)%3*14),cv2.FONT_HERSHEY_SIMPLEX,0.4,col,1,cv2.LINE_AA)
cv2.putText(pl,'median gray vs px from predicted back line (t=31.48s, rows 440-930)',(6,H-8),cv2.FONT_HERSHEY_SIMPLEX,0.4,(0,0,0),1,cv2.LINE_AA)
cap=np.full((110,W,3),255,np.uint8)
for i,(col,t_) in enumerate((((0,0,255),'red: back edge, T=150'),((0,200,255),'yellow: seam h=78'),((0,200,0),'green: front face (camera solved from front-face points only)'),((255,160,0),'blue: where the back edge would be if T=0.161 units (P0-D)'))):
    cv2.putText(cap,t_,(6,20+i*24),cv2.FONT_HERSHEY_SIMPLEX,0.45,col,1,cv2.LINE_AA)
def pad(im,w):
    return im if im.shape[1]==w else cv2.copyMakeBorder(im,0,0,0,w-im.shape[1],cv2.BORDER_CONSTANT,value=(255,255,255))
right=np.vstack([pad(a,W),pad(b,W),pad(pl,W),pad(cap,W)])
full2=cv2.resize(full,None,fx=right.shape[0]/1080,fy=right.shape[0]/1080,interpolation=cv2.INTER_AREA)
imw(PROJ+'/captures/cassette/v2_t31_overlay.jpg',np.hstack([full2,right]))
print('ok',right.shape,full2.shape)
