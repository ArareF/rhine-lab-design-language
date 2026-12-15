import cv2, numpy as np, glob, os, sys
SP = os.path.dirname(os.path.abspath(__file__))
def frames(prefix):
    fs = sorted(glob.glob(os.path.join(SP,'seq',prefix+'_*.jpg')))
    return fs
def clahe(img, clip=3.0, grid=8):
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB)
    c = cv2.createCLAHE(clipLimit=clip, tileGridSize=(grid,grid))
    lab[...,0] = c.apply(lab[...,0])
    return cv2.cvtColor(lab, cv2.COLOR_LAB2BGR)
def unsharp(img, sigma=2.0, amt=1.0):
    b = cv2.GaussianBlur(img,(0,0),sigma)
    return cv2.addWeighted(img,1+amt,b,-amt,0)
def stretch(img, lo=1, hi=99):
    # 按百分位拉伸（每通道同一映射，保留色相）
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY).astype(np.float32)
    a,b = np.percentile(g,[lo,hi]); 
    out = np.clip((img.astype(np.float32)-a)/(b-a+1e-6),0,1)*255
    return out.astype(np.uint8)
def crop_zoom(img, x,y,w,h,z,interp=cv2.INTER_LANCZOS4):
    return cv2.resize(img[y:y+h,x:x+w],None,fx=z,fy=z,interpolation=interp)
def grid(img, x0,y0,z, step=50, color=(255,0,0)):
    # 在放大的裁切上画原始像素坐标刻度
    out = img.copy(); h,w = out.shape[:2]
    sx = (int(x0/step)+1)*step
    for X in range(sx, int(x0+w/z)+1, step):
        px = int((X-x0)*z); cv2.line(out,(px,0),(px,14),color,1); cv2.putText(out,str(X),(px+2,12),cv2.FONT_HERSHEY_SIMPLEX,0.4,color,1,cv2.LINE_AA)
        cv2.line(out,(px,0),(px,h),color,1) if False else None
    sy = (int(y0/step)+1)*step
    for Y in range(sy, int(y0+h/z)+1, step):
        py = int((Y-y0)*z); cv2.line(out,(0,py),(14,py),color,1); cv2.putText(out,str(Y),(16,py+4),cv2.FONT_HERSHEY_SIMPLEX,0.4,color,1,cv2.LINE_AA)
    return out
def ecc_stack(paths, x,y,w,h, ref=None, margin=30, mode=cv2.MOTION_AFFINE, iters=200):
    # 把若干帧的裁切区对齐到 ref 帧后取中值，压掉压缩噪声
    imgs = [cv2.imread(p) for p in paths]
    ref = len(imgs)//2 if ref is None else ref
    R = imgs[ref][y:y+h,x:x+w]
    Rg = cv2.GaussianBlur(cv2.cvtColor(R,cv2.COLOR_BGR2GRAY),(0,0),1).astype(np.float32)
    out=[R.astype(np.float32)]
    crit=(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,iters,1e-6)
    for i,im in enumerate(imgs):
        if i==ref: continue
        T=np.eye(2,3,dtype=np.float32)
        T[0,2]=-x; T[1,2]=-y
        g=cv2.GaussianBlur(cv2.cvtColor(im,cv2.COLOR_BGR2GRAY),(0,0),1).astype(np.float32)
        # 只对 ROI 配准：先平移到 ROI，再估计
        G=np.float32([[1,0,0],[0,1,0]])
        Mg=g[y:y+h,x:x+w]
        try:
            cc,G=cv2.findTransformECC(Rg,Mg,G,mode,crit,None,5)
        except cv2.error as e:
            continue
        # 用 full frame 采样以避免边缘缺失
        A=np.vstack([G,[0,0,1]])
        S=np.array([[1,0,x],[0,1,y],[0,0,1]],dtype=np.float64)
        F=S@A
        W=cv2.warpAffine(im,F[:2].astype(np.float32),(w,h),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP if False else cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE) if False else None
        W=cv2.warpAffine(im,np.linalg.inv(np.vstack([F[:2],[0,0,1]]))[:2] if False else F[:2],(w,h),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
        out.append(W.astype(np.float32))
    med=np.median(np.stack(out),axis=0)
    return np.clip(med,0,255).astype(np.uint8), len(out)
