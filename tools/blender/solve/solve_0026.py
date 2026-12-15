import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
from scipy.optimize import least_squares
import cassette_layout as L
CX,CY=960,540
yt=L.yt
T=L.T
# 世界坐标 PC：(X, Y真, Z=-h)，原点=阵列盒 A 的左上背角
Bk=L.BLOCK
bx0,bx1=Bk['x0']+5,Bk['x1']+5   # 35s 校正读到的是前脸，含约 5 PC 视差
by0,by1=yt(Bk['y0'])+3,yt(Bk['y1'])+3
hB=L.BLOCK_FRONT_H; hBb=L.BLOCK_BASE_H
Sc=L.SCREWS[0]['screw']; sx,sy=Sc[0],yt(Sc[1])
la=L.LABEL; lx0,lx1=la['x0'],la['x1']; ly0,ly1=yt(la['y0']),yt(la['y1'])
rule=yt(302)
SEAM=L.SEAM_H
pts=[] # plate, X,Y,h,u,v,w
A='A';P='P'
pts+=[(A,0,0,0,994,634.5,1),(A,0,0,SEAM,1015,636.5,1),(A,bx0,by0,hBb,1036,625,1),(A,bx0,by0,hB,1051,628,1),(A,bx1,by0,hB,1068.5,615,1),(A,bx1,by0,hBb,1052.5,612.5,1),
      (A,bx0,by1,hB,1051,660,1),(A,bx1,by1,hB,1068.6,647,1),(A,3000,0,0,1321,393,1),(A,3000,0,T,1359,399,1),(A,sx,sy,T,1353.5,424.4,1)]
pts+=[(P,0,0,SEAM,519,297,1),(P,bx0,by0,hBb,544,285,1),(P,bx0,by0,hB,555.4,288.4,1),(P,bx1,by0,hB,576,278,1),(P,bx1,by0,hBb,565,275.6,1),(P,bx0,by1,hB,555.4,320.4,1),(P,bx1,by1,hB,576,309,1),
      (P,lx0,ly0,T,587.5,328.75,1),(P,lx1,ly0,T,653.1,291.9,1),(P,lx1,ly1,T,655,350,1),(P,lx0,ly1,T,587.1,390.6,1),(P,lx0+11,rule,T,588.75,356.9,1),(P,lx1-13,rule,T,653.75,320,1),
      (P,sx,sy,T,899.5,121.5,1),(P,3000,0,T,906.5,94,1)]
def res(x):
    rv=x[:3];tv=x[3:6];f=x[6];d=x[7:10]
    K=np.array([[f,0,CX],[0,f,CY],[0,0,1]],float)
    o=[]
    for pl,X,Y,h,u,v,w in pts:
        p3=np.array([X,Y,-h],float)
        if pl=='P': p3=p3+d
        p,_=cv2.projectPoints(p3.reshape(1,3),rv,tv,K,None)
        o+=[(p[0,0,0]-u)*w,(p[0,0,1]-v)*w]
    return np.array(o)
x0=np.load(SP+'/out/fit26.npy')
x0=np.r_[x0[:3],x0[3:6],x0[6],x0[14:17]]
r=least_squares(res,x0,method='lm')
x=r.x; print('rms',np.sqrt((r.fun**2).mean()),'f',x[6],'d',x[7:10])
print(np.round(r.fun.reshape(-1,2),1).tolist())
rv,tv,f,dP=x[:3],x[3:6],x[6],x[7:10]
K=np.array([[f,0,CX],[0,f,CY],[0,0,1]],float)
def proj(X,Y,h,d=(0,0,0)):
    p,_=cv2.projectPoints(np.array([X+d[0],Y+d[1],-h+d[2]],float).reshape(1,3),rv,tv,K,None); return p[0,0]
# 第一排（抽出盒所在排）：用方块 C 角解每盒的 dY、dZ（dX 取 A 的 0）
row1={ -8:(32,520.6),-7:(93.5,501),-6:(158,484),-5:(222.6,464.5),-4:(290,445),-3:(354.8,425.8),-2:(419.4,403),-1:(487,384),
       1:(624.5,396.8),2:(696.8,432),3:(767.7,471),4:(838.7,509.7),5:(909.7,548.4),6:(980,588),7:(1051,628),8:(1123.3,663),9:(1196.7,700),10:(1270,736.7),
       11:(1341,773),12:(1414.7,808),13:(1490,845),14:(1565,881),15:(1640,918.7),16:(1716.7,954.7)}
sol1={}
for k,(u,v) in row1.items():
    def rr(q): 
        p=proj(bx0,by0,hB,(dP[0]*(1-abs(k)/7.0)*0,q[0],q[1]))
        return [p[0]-u,p[1]-v]
    s=least_squares(rr,[0,dP[2]-k*257.0],method='lm')
    sol1[k]=(float(s.x[0]),float(s.x[1]))
print('row1');
for k in sorted(sol1): print(k,np.round(sol1[k],0), 'dZ/k' , round((dP[2]-sol1[k][1])/k,1) if k else '')
json.dump(dict(rv=rv.tolist(),tv=tv.tolist(),f=float(f),dP=dP.tolist(),row1={str(k):v for k,v in sol1.items()}),open(SP+'/out/cam26.json','w'),indent=1)
