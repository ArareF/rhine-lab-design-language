import sys, numpy as np, json, cv2
from scipy.optimize import least_squares
f=np.load(sys.argv[1])
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
P=S['pulled']
def uv(x,y,h):
    q,_=cv2.projectPoints(np.array([[x+P['dx'],y+P['dy'],-h+P['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None); return q[0,0]
poly=np.array([uv(x,y,h) for x,y,h in [(0,0,0),(3000,0,0),(3000,0,150),(3000,700,150),(0,1000,150),(0,1000,0)]],np.int32)
m=np.ones(f.shape,np.uint8); cv2.fillPoly(m,[poly],0)
m=cv2.erode(m,np.ones((25,25),np.uint8))
H,W=f.shape
yy,xx=np.mgrid[0:H:6,0:W:6]
F=f[::6,::6]; M=m[::6,::6]>0
sel=np.isfinite(F)&M
# 只看阵列所在的范围：画面最上面完全是背景，f 没有意义
sel&=yy>120
u=(xx[sel]+.5)/W; v=1-(yy[sel]+.5)/H; t=F[sel]
def model(p,u,v):
    cu,cv_,au,av,r0,r1,pw=p
    r=(np.abs((u-cu)/au)**pw+np.abs((v-cv_)/av)**pw)**(1/pw)
    x=np.clip((r-r0)/(r1-r0),0,1); return x*x*(3-2*x)
p0=[.537,.373,.62,.421,.335,1.083,3.22]
print('当前 RMS',np.sqrt(((model(p0,u,v)-t)**2).mean()))
res=least_squares(lambda p:model(p,u,v)-np.clip(t,0,1),p0,loss='soft_l1',f_scale=.1,bounds=([.3,.2,.3,.2,.05,.6,1.5],[.7,.6,1.2,.8,.7,1.8,8]))
print('拟合',[round(float(a),3) for a in res.x],'RMS',np.sqrt(((model(res.x,u,v)-t)**2).mean()))
