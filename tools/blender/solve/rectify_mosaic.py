from enh import *
fs=frames('b')
idx=[25,28,31,34,36,38,40,42,44,46]
Hr=np.load(SP+'/out/Hr.npy',allow_pickle=True).item()
corners=np.float32([[436,337.5],[1455.5,339],[1447.5,1012],[443,1012]])
PAD=100; PW=2522; PH=1681
dst=np.float32([[PAD,PAD],[PAD+PW,PAD],[PAD+PW,PAD+PH],[PAD,PAD+PH]])
R=cv2.getPerspectiveTransform(corners,dst)
np.save(SP+'/out/R2.npy',R)
size=(PW+2*PAD,PH+2*PAD)
mask=np.full((1080,1920),255,np.uint8)
for (x,y,w,h) in [(40,100,320,140),(1560,930,330,50),(880,1010,180,60)]:
    mask[y:y+h,x:x+w]=0
canvas=np.zeros((size[1],size[0],3),np.uint8)
raw=np.zeros_like(canvas)
base=None
for i in idx:
    im=cv2.imread(fs[i])
    T=R@Hr[i]
    w=cv2.warpPerspective(im,T,size,flags=cv2.INTER_LANCZOS4)
    v=cv2.warpPerspective(mask,T,size,flags=cv2.INTER_NEAREST)
    vb=cv2.erode(v,np.ones((15,15),np.uint8))
    e=clahe(w,clip=3.0,grid=12)
    canvas[vb>0]=e[vb>0]; raw[vb>0]=w[vb>0]
    if i==25:
        base=w.copy(); cv2.imwrite(SP+'/out/rect_base35.png',w)
cv2.imwrite(SP+'/out/rect_full.png',canvas)
cv2.imwrite(SP+'/out/rect_raw.png',raw)
cv2.imwrite(SP+'/out/rect_overview.jpg',cv2.resize(canvas,None,fx=0.5,fy=0.5,interpolation=cv2.INTER_AREA),[cv2.IMWRITE_JPEG_QUALITY,85])
# 正视图：35.0s 多帧中值（真实色）
sel=[23,24,25,26,27]
stack=[]
for i in sel:
    im=cv2.imread(fs[i])
    if i==25: T=R
    else:
        # 邻帧与基帧几乎相同，用 ECC 平移+缩放
        g0=cv2.cvtColor(cv2.imread(fs[25]),cv2.COLOR_BGR2GRAY).astype(np.float32)
        g1=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(np.float32)
        Wm=np.eye(3,dtype=np.float32)
        try:
            _,Wm=cv2.findTransformECC(g0,g1,Wm,cv2.MOTION_HOMOGRAPHY,(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,100,1e-6),None,3)
        except cv2.error as e: print(e)
        T=R@np.linalg.inv(Wm)
    stack.append(cv2.warpPerspective(im,T,size,flags=cv2.INTER_CUBIC))
med=np.median(np.stack(stack),axis=0).astype(np.uint8)
cv2.imwrite(SP+'/out/rect_base35_med.png',med)
print('ok')
