import cv2,numpy as np
d=cv2.imread('out/depth.png',cv2.IMREAD_UNCHANGED).astype(np.float32)
if d.ndim==3: d=d[...,0]
d=25+d/65535*30
o=cv2.imread('seq/a_011.jpg').astype(np.float32)
c=cv2.imread('out/c_nofog.png').astype(np.float32)
bg=np.array([227,232,237],np.float32)
# 只用亮度：F=(o-c)/(bg-c)
oL=o.mean(axis=2); cL=c.mean(axis=2); bL=bg.mean()
F=(oL-cL)/(bL-cL+1e-3)
valid=(bL-cL>25)&(d<54)
print('depth range',np.percentile(d[d<54],[1,50,99]))
for a,b in zip(np.arange(26,54,2),np.arange(28,56,2)):
    m=valid&(d>=a)&(d<b)
    if m.sum()>500:
        print(a,b,'n',m.sum(),'F p25/50/75',np.round(np.percentile(F[m],[25,50,75]),2))
# 分区：左/中/右
for name,(x0,x1) in {'left':(0,640),'mid':(640,1280),'right':(1280,1920)}.items():
    print(name)
    xx=np.zeros_like(d,bool); xx[:,x0:x1]=True
    for a,b in zip(np.arange(28,52,4),np.arange(32,56,4)):
        m=valid&xx&(d>=a)&(d<b)
        if m.sum()>300: print(' ',a,b,'F50',round(float(np.median(F[m])),2))
vis=np.clip((F+0.2)/1.2,0,1)*255
cv2.imwrite('out/F.jpg',cv2.resize(vis.astype(np.uint8),None,fx=0.5,fy=0.5))
