# 从无淡出的渲染估每处需要的淡出系数 f：O = (1−f)·M0 + f·BG（线性），分格打印，和解析式对比。
import sys, numpy as np, cv2
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=90):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
def lin(x):
    x=x/255.0; return np.where(x<=0.04045,x/12.92,((x+0.055)/1.055)**2.4)
oP,m0P,mP=sys.argv[1:4]
o=rd(oP).astype(np.float32); m0=cv2.resize(rd(m0P),(1920,1080)).astype(np.float32); m=cv2.resize(rd(mP),(1920,1080)).astype(np.float32)
BG=np.array([226,230,235],np.float32) # BGR
mask=np.ones(o.shape[:2],np.uint8)
for (x0,y0,x1,y1) in [(30,90,350,240),(690,520,1100,660),(1330,590,1560,640),(480,1030,720,1060),(1560,990,1860,1010),(960,620,1920,640),(40,500,60,520),(40,590,60,610),(460,590,480,610),(980,490,1000,510),(980,590,1000,610),(1350,490,1370,510),(1350,590,1370,610)]:
    mask[y0:y1,x0:x1]=0
s=10
w=cv2.GaussianBlur(mask.astype(np.float32),(0,0),s)+1e-3
def bl(a): return cv2.GaussianBlur((a*mask[...,None]).astype(np.float32),(0,0),s)/w[...,None]
O,M0,M=bl(lin(o)),bl(lin(m0)),bl(lin(m))
LB=lin(BG)
num=((LB-M0)*(O-M0)).sum(axis=2); den=((LB-M0)**2).sum(axis=2)+1e-5
f=np.clip(num/den,-0.2,1.2)
num2=((LB-M0)*(M-M0)).sum(axis=2); fm=np.clip(num2/den,-0.2,1.2)
conf=np.sqrt(den)
f[conf<0.15]=np.nan; fm[conf<0.15]=np.nan
print('需要的 f（原片），格 8×6，nan 表示模型和背景太接近')
H,W=f.shape
for j in range(6):
    print(' '.join('%5.2f'%np.nanmedian(f[j*H//6:(j+1)*H//6,i*W//8:(i+1)*W//8]) for i in range(8)),'   |  ',' '.join('%5.2f'%np.nanmedian(fm[j*H//6:(j+1)*H//6,i*W//8:(i+1)*W//8]) for i in range(8)))
vis=np.hstack([np.clip(np.nan_to_num(f,nan=0.0)*255,0,255),np.clip(np.nan_to_num(fm,nan=0.0)*255,0,255)]).astype(np.uint8)
wr(sys.argv[4],cv2.resize(cv2.applyColorMap(vis,cv2.COLORMAP_VIRIDIS),None,fx=0.4,fy=0.4))
np.save(sys.argv[4]+'.npy',f)
