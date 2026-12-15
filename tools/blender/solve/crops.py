# 用法：crops.py 渲染 原片 输出：全帧 + 三处放大（左原片/右渲染）
import sys,cv2,numpy as np
a=cv2.imread(sys.argv[1]); b=cv2.imread(sys.argv[2]); out=sys.argv[3]
if a.shape[:2]!=b.shape[:2]: a=cv2.resize(a,(b.shape[1],b.shape[0]),interpolation=cv2.INTER_CUBIC)
R=[(490,270,700,500,'pulled corner'),(975,560,1245,800,'tabs'),(1180,330,1480,520,'screws')]
rows=[]
W=620
for x0,y0,x1,y1,t in R:
    z=W/(x1-x0)
    A=cv2.resize(b[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC); B=cv2.resize(a[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC)
    cv2.putText(A,'orig '+t,(6,16),cv2.FONT_HERSHEY_SIMPLEX,0.5,(0,0,255),1,cv2.LINE_AA); cv2.putText(B,'model',(6,16),cv2.FONT_HERSHEY_SIMPLEX,0.5,(0,0,255),1,cv2.LINE_AA)
    rows.append(np.hstack([A,B]))
mw=max(r.shape[1] for r in rows)
cv2.imwrite(out,np.vstack(rows),[cv2.IMWRITE_JPEG_QUALITY,88])
