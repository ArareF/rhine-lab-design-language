from enh import *
fs=frames('b')
idx=[25,28,31,34,36,38,40,42,44,46]   # 35.0s 起逐步推近
imgs={i:cv2.imread(fs[i]) for i in idx}
def gray(im):
    g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)
    return cv2.createCLAHE(3.0,(8,8)).apply(g)
mask=np.full((1080,1920),255,np.uint8)
for (x,y,w,h) in [(40,100,320,140),(1560,930,330,50),(880,1010,180,60)]:
    mask[y:y+h,x:x+w]=0
ak=cv2.AKAZE_create(threshold=0.0005)
kp={};de={}
for i in idx:
    kp[i],de[i]=ak.detectAndCompute(gray(imgs[i]),mask)
bf=cv2.BFMatcher(cv2.NORM_HAMMING)
H={25:np.eye(3)}
prev=25
for i in idx[1:]:
    m=bf.knnMatch(de[i],de[prev],k=2)
    good=[a for a,b in m if a.distance<0.8*b.distance]
    src=np.float32([kp[i][a.queryIdx].pt for a in good]); dst=np.float32([kp[prev][a.trainIdx].pt for a in good])
    Hi,inl=cv2.findHomography(src,dst,cv2.RANSAC,1.5)
    H[i]=H[prev]@Hi
    # 缩放量：线性部分的 sqrt(det)
    print(i,'matches',len(good),'inliers',int(inl.sum()),'zoom',round(float(np.sqrt(abs(np.linalg.det(H[i][:2,:2])))) ,3))
    prev=i
np.save(SP+'/out/H.npy',H,allow_pickle=True)
# 盒面四角（35.0s 帧的原始像素）→ 校正画布
corners=np.float32([[441.4,339.3],[1453.6,339.3],[1446.4,1010.7],[447.1,1009.3]])
S=2.5 # 画布比例
W=int(1009*S); Hh=int(W/1.5)
pad=int(40*S)
dst=np.float32([[pad,pad],[pad+W,pad],[pad+W,pad+Hh],[pad,pad+Hh]])
R=cv2.getPerspectiveTransform(corners,dst)
np.save(SP+'/out/R.npy',R)
canvas=None; 
size=(W+2*pad,Hh+2*pad)
layers=[]
for i in idx:
    T=R@H[i]
    w=cv2.warpPerspective(imgs[i],T,size,flags=cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_CONSTANT)
    v=cv2.warpPerspective(np.full((1080,1920),255,np.uint8),T,size,flags=cv2.INTER_NEAREST)
    # 蒙掉叠加层的位置
    mv=cv2.warpPerspective(mask,T,size,flags=cv2.INTER_NEAREST)
    v=cv2.bitwise_and(v,mv)
    layers.append((w,v))
# 低→高放大依次覆盖（CLAHE 后色调差异不影响描线）
canvas=np.zeros((size[1],size[0],3),np.uint8)
for w,v in layers:
    e=clahe(w,clip=3.0,grid=12)
    vb=cv2.erode(v,np.ones((9,9),np.uint8))
    canvas[vb>0]=e[vb>0]
cv2.imwrite(SP+'/out/rect_full.png',canvas)
# 总览
ov=cv2.resize(canvas,None,fx=0.5,fy=0.5,interpolation=cv2.INTER_AREA)
cv2.imwrite(SP+'/out/rect_overview.jpg',ov,[cv2.IMWRITE_JPEG_QUALITY,85])
print(canvas.shape,'pad',pad,'W',W,'H',Hh)
