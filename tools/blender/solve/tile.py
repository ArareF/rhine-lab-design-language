from enh import *
import sys
PAD=100; PW=2522; PH=1681
S=PW/3000.0  # 校正画布 px / PC 单位
def pc2c(x,y): return (PAD+x*S, PAD+y*S)
def tile(img, x0,y0,x1,y1, width=1400, step=100, out=None, overlay=None, label=True):
    cx0,cy0=pc2c(x0,y0); cx1,cy1=pc2c(x1,y1)
    cx0=int(cx0);cy0=int(cy0);cx1=int(cx1);cy1=int(cy1)
    H,W=img.shape[:2]
    # 超出画布时补边
    crop=np.zeros((cy1-cy0,cx1-cx0,3),np.uint8)
    sx0=max(cx0,0);sy0=max(cy0,0);sx1=min(cx1,W);sy1=min(cy1,H)
    crop[sy0-cy0:sy1-cy0,sx0-cx0:sx1-cx0]=img[sy0:sy1,sx0:sx1]
    z=width/(cx1-cx0)
    o=cv2.resize(crop,None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC)
    zp=z*S
    if overlay is not None: overlay(o,x0,y0,zp)
    # 网格
    color=(255,60,0)
    X=(int(x0/step)+ (1 if x0%step else 0))*step
    while X<=x1:
        px=int((X-x0)*zp)
        ov=o.copy(); cv2.line(ov,(px,0),(px,o.shape[0]),color,1); o=cv2.addWeighted(ov,0.28,o,0.72,0)
        if label: cv2.putText(o,str(X),(px+2,12),cv2.FONT_HERSHEY_SIMPLEX,0.42,color,1,cv2.LINE_AA)
        X+=step
    Y=(int(y0/step)+ (1 if y0%step else 0))*step
    while Y<=y1:
        py=int((Y-y0)*zp)
        ov=o.copy(); cv2.line(ov,(0,py),(o.shape[1],py),color,1); o=cv2.addWeighted(ov,0.28,o,0.72,0)
        if label: cv2.putText(o,str(Y),(2,py-2),cv2.FONT_HERSHEY_SIMPLEX,0.42,color,1,cv2.LINE_AA)
        Y+=step
    if out: cv2.imwrite(out,o,[cv2.IMWRITE_JPEG_QUALITY,88])
    return o
if __name__=='__main__':
    src=cv2.imread(SP+'/out/rect_full.png')
    a=[int(v) for v in sys.argv[1:5]]; name=sys.argv[5]; w=int(sys.argv[6]) if len(sys.argv)>6 else 1400; st=int(sys.argv[7]) if len(sys.argv)>7 else 100
    print(tile(src,*a,width=w,step=st,out=SP+'/out/'+name+'.jpg').shape)
