import cv2, numpy as np
CX,CY=960,540
def solve(obj,img,f,rvec=None,tvec=None):
    K=np.array([[f,0,CX],[0,f,CY],[0,0,1]],float)
    obj=np.array(obj,float); img=np.array(img,float)
    if rvec is None:
        ok,rvec,tvec=cv2.solvePnP(obj,img,K,None,flags=cv2.SOLVEPNP_SQPNP)
    ok,rvec,tvec=cv2.solvePnP(obj,img,K,None,rvec,tvec,useExtrinsicGuess=True,flags=cv2.SOLVEPNP_ITERATIVE)
    p,_=cv2.projectPoints(obj,rvec,tvec,K,None)
    e=np.linalg.norm(p.reshape(-1,2)-img,axis=1)
    return rvec,tvec,K,float(np.sqrt((e**2).mean())),e
def scan(obj,img,fs=None):
    best=None; res=[]
    fs=fs if fs is not None else list(range(1200,12000,200))
    for f in fs:
        rv,tv,K,rms,e=solve(obj,img,f)
        res.append((f,rms))
        if best is None or rms<best[3]: best=(rv,tv,K,rms,e,f)
    return best,res
def proj(rv,tv,K,P):
    p,_=cv2.projectPoints(np.array(P,float).reshape(-1,3),rv,tv,K,None); return p.reshape(-1,2)
