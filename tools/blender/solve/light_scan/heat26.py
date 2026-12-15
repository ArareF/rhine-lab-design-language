import numpy as np, cv2, sys
sys.path.insert(0,'./tools/blender/solve/light_scan')
import probes3 as P
o=P.rd(P.FR['26']); m=cv2.resize(P.rd(sys.argv[1]),(1920,1080),interpolation=cv2.INTER_CUBIC)
ol=cv2.GaussianBlur(o,(0,0),5); ml=cv2.GaussianBlur(m,(0,0),5)
d=ml.mean(axis=2)-ol.mean(axis=2)
dw=(ml[...,2]-ml[...,0])-(ol[...,2]-ol[...,0])
def hm(a,s):
    h=np.zeros(a.shape+(3,),np.uint8); dd=np.clip(a/s,-1,1)
    h[...,2]=(255*np.clip(dd,0,1)).astype(np.uint8); h[...,0]=(255*np.clip(-dd,0,1)).astype(np.uint8)
    return h
s=np.hstack([hm(d,30),hm(dw,30)])
s=cv2.resize(s,(1600,450),interpolation=cv2.INTER_AREA)
ok,b=cv2.imencode('.jpg',s,[cv2.IMWRITE_JPEG_QUALITY,85]); open(sys.argv[2],'wb').write(b.tobytes())
mask=ol.mean(axis=2)<225
print('全图 L 差: 中值 %.1f P5 %.1f P95 %.1f；R-B 差: 中值 %.1f P5 %.1f P95 %.1f（只算阵列区）'%(np.median(d[mask]),np.percentile(d[mask],5),np.percentile(d[mask],95),np.median(dw[mask]),np.percentile(dw[mask],5),np.percentile(dw[mask],95)))
