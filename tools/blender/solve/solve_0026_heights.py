import os
SP=os.path.dirname(os.path.abspath(__file__))
import numpy as np, cv2
from scipy.optimize import least_squares
CX,CY=960,540
# 坐标：X 右、Y 下（PC）、h 为距背面的高度（朝外为正）
# 右手系：把 h 转成 Z=-h（Z 朝里）
# 未知量：rvec(3) tvec(3) f；高度 hb(倒角线) hB(方块前脸) hBb(方块根) hL(标签) hS(螺丝) hR(右上角) hM(浮雕字)；抽出盒相对阵列盒的偏移 dX dY dZ
names=['hb','hB','hBb','hL','hS','hR','hM']
pts=[]  # (plate, X,Y,hname or number, u,v, weight)
A='A';P='P'
BX0,BX1,BY0,BY1=132,282,12,124  # 方块在盒面上的范围（校正视差后）
pts+=[(A,0,0,0.0,994,634.5,1),(A,0,0,'hb',1015,636.5,1),
      (A,BX0,BY0,'hBb',1036,625,1),(A,BX0,BY0,'hB',1051,628,1),(A,BX1,BY0,'hB',1068.5,615,1),(A,BX1,BY0,'hBb',1052.5,612.5,1),
      (A,BX0,BY1,'hB',1051,660,1),(A,BX1,BY1,'hB',1068.6,647,1),
      (A,3000,0,0.0,1321,393,1),(A,3000,0,'hR',1359,399,1),(A,2930,92,'hS',1353.5,424.4,1)]
pts+=[(P,0,0,'hb',519,297,1),(P,BX0,BY0,'hBb',544,285,1),(P,BX0,BY0,'hB',555.4,288.4,1),(P,BX1,BY0,'hB',576,278,1),(P,BX1,BY0,'hBb',565,275.6,1),
      (P,BX0,BY1,'hB',555.4,320.4,1),(P,BX1,BY1,'hB',576,309,1),
      (P,334,195,'hL',587.5,328.75,1),(P,854,195,'hL',653.1,291.9,1),(P,854,419,'hL',655,350,1),(P,334,419,'hL',587.1,390.6,1),
      (P,345,302,'hL',588.75,356.9,1),(P,841,302,'hL',653.75,320,1),
      (P,2930,92,'hS',899.5,121.5,1),(P,3000,0,'hR',906.5,94,1),(P,100,740,'hM',557,503,0.5)]
def unpack(x):
    return dict(rv=x[:3],tv=x[3:6],f=x[6],h=dict(zip(names,x[7:14])),d=x[14:17])
def res(x,fix_f=None):
    u=unpack(x); f=fix_f if fix_f else u['f']
    K=np.array([[f,0,CX],[0,f,CY],[0,0,1]],float)
    out=[]
    for pl,X,Y,h,uu,vv,w in pts:
        H=h if isinstance(h,float) else u['h'][h]
        P3=np.array([X,Y,-H],float)
        if pl=='P': P3=P3+u['d']
        p,_=cv2.projectPoints(P3.reshape(1,3),u['rv'],u['tv'],K,None)
        out+=[(p[0,0,0]-uu)*w,(p[0,0,1]-vv)*w]
    return np.array(out)
# 初值：沿用 PnP
x0=np.r_[cv2.Rodrigues(np.array([[0.417,-0.001,-0.909],[-0.292,0.947,-0.135],[0.861,0.322,0.394]]))[0].ravel(),[-500,300,25000.],7000,76,150,100,150,100,130,110,[-1800,-1200,-1000.]]
for ff in [3000,4000,5000,6000,7000,8000,10000]:
    r=least_squares(lambda x:res(x,ff),x0,method='lm')
    u=unpack(r.x); rms=np.sqrt((r.fun**2).mean())
    print('f',ff,'rms %.2f'%rms,{k:round(v,1) for k,v in u['h'].items()},'d',np.round(u['d'],0))
r=least_squares(lambda x:res(x,None),x0,method='lm')
u=unpack(r.x); print('free f',round(u['f']),'rms %.2f'%np.sqrt((r.fun**2).mean()),{k:round(v,1) for k,v in u['h'].items()},'d',np.round(u['d'],0))
e=r.fun.reshape(-1,2)
for p,ee in zip(pts,e): print(p[0],p[1],p[2],p[3],np.round(ee,1))
np.save(SP+'/out/fit26.npy',r.x)
R,_=cv2.Rodrigues(u['rv']); print('R',np.round(R,3)); print('t',np.round(u['tv'],0))
