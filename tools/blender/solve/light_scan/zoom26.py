# 26s 对比：z4.py 输出.jpg 图1 图2 ...：上面全帧，下面 500,300-1000,800 放大。第一张是原片
import sys, numpy as np, cv2
sys.path.insert(0,'./tools/blender/solve/light_scan')
import probes3 as P
out=sys.argv[1]; ps=sys.argv[2:]
o=P.rd(P.FR['26'])
ims=[o]+[cv2.resize(P.rd(p),(1920,1080),interpolation=cv2.INTER_CUBIC) for p in ps]
row1=[cv2.resize(i,(640,360),interpolation=cv2.INTER_AREA) for i in ims]
row2=[cv2.resize(i[300:800,500:1000],(640,640),interpolation=cv2.INTER_CUBIC) for i in ims]
s=np.vstack([np.hstack(row1),np.hstack(row2)]).clip(0,255).astype(np.uint8)
if s.shape[1]>1920: s=cv2.resize(s,None,fx=1920/s.shape[1],fy=1920/s.shape[1],interpolation=cv2.INTER_AREA)
ok,b=cv2.imencode('.jpg',s,[cv2.IMWRITE_JPEG_QUALITY,88]); open(out,'wb').write(b.tobytes())
