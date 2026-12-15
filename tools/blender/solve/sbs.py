# 用法：sbs.py 渲染 原片 输出 [宽]：上原片、下渲染，并打印几处色值
import sys,cv2,numpy as np
a=cv2.imread(sys.argv[1]); b=cv2.imread(sys.argv[2]); out=sys.argv[3]; W=int(sys.argv[4]) if len(sys.argv)>4 else 1100
if a.shape[:2]!=b.shape[:2]: a=cv2.resize(a,(b.shape[1],b.shape[0]),interpolation=cv2.INTER_CUBIC)
s=W/b.shape[1]
A=cv2.resize(b,None,fx=s,fy=s,interpolation=cv2.INTER_AREA); B=cv2.resize(a,None,fx=s,fy=s,interpolation=cv2.INTER_AREA)
cv2.imwrite(out,np.vstack([A,B]),[cv2.IMWRITE_JPEG_QUALITY,88])
def st(x0,y0,x1,y1):
    return np.round(b[y0:y1,x0:x1].mean(axis=(0,1))[::-1],0).astype(int).tolist(), np.round(a[y0:y1,x0:x1].mean(axis=(0,1))[::-1],0).astype(int).tolist()
spots={'bg':(30,30,200,90),'pullFace':(640,190,700,220),'pullLabelNear':(600,300,620,320),'stripA':(998,660,1010,720),'stripB':(1018,660,1030,720),'belowBlock':(1040,680,1048,720),'gapDark':(1056,680,1066,720),'topBand':(1090,575,1100,580),'blockTop':(1050,616,1062,622),'blockFront':(1055,630,1065,650),'faceFar':(1230,430,1250,450),'gold':(250,720,270,735)}
for k,r in spots.items():
    o,m=st(*r); print('%-14s orig %s model %s'%(k,o,m))
