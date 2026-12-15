import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
from scipy.optimize import least_squares
import cassette_layout as L
C=json.load(open(SP+'/out/cam26.json'))
rv,tv,f=np.array(C['rv']),np.array(C['tv']),C['f']; dP=np.array(C['dP'])
K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
yt=L.yt;T=L.T
def proj(X,Y,h,d=(0,0,0)):
    p,_=cv2.projectPoints(np.array([X+d[0],Y+d[1],-h+d[2]],float).reshape(1,3),rv,tv,K,None); return p[0,0]
Sc=L.SCREWS[0]['screw']; sx,sy=Sc[0],yt(Sc[1])
Bk=L.BLOCK; bx0=Bk['x0']+5; by0=yt(Bk['y0'])+3; hB=L.BLOCK_FRONT_H
screws=[(495.5,603),(566.5,622.6),(636.8,650.3),(707.7,677.4),(778.7,704.5),(849.7,733),(921.3,759.4),(993,790),(1066.7,815),(1140,841),(1214.7,868.7),(1290,895),(1364.7,922),(1440,948),(1516.7,976.7),(1593,996.7)]
blocks=[(64.5,848.4),(140.6,867.7),(218,900),(295.5,932),(373,964.5),(451.6,996.8),(532,1029)]
P=257.0
for j in range(-3,6):
    out=[]
    for i,(u,v) in enumerate(screws):
        k=i+j
        dz=dP[2]-k*P
        def rr(q):
            p=proj(sx,sy,T,(q[0],q[1],dz)); return [p[0]-u,p[1]-v]
        s=least_squares(rr,[-3300,0],method='lm'); out.append((k,s.x[0],s.x[1]))
    dx=np.array([o[1] for o in out]); print('j',j,'dX mean',round(dx.mean(),1),'std',round(dx.std(),1),'dY',np.round([o[2] for o in out],0)[:8])
print('--- row2 screws k=i')
DX2=-3298.0
r2={}
for i,(u,v) in enumerate(screws):
    dz=dP[2]-i*P
    s=least_squares(lambda q:[proj(sx,sy,T,(DX2,q[0],q[1]))[0]-u,proj(sx,sy,T,(DX2,q[0],q[1]))[1]-v],[0,dz],method='lm')
    r2[i]=(s.x[0],s.x[1]); print(i,np.round(s.x,0),'k=',round((dP[2]-s.x[1])/P,2))
print('--- row2 blocks')
for (u,v) in blocks:
    s=least_squares(lambda q:[proj(bx0,by0,hB,(DX2,q[0],q[1]))[0]-u,proj(bx0,by0,hB,(DX2,q[0],q[1]))[1]-v],[0,dP[2]],method='lm')
    print((u,v),np.round(s.x,0),'k=',round((dP[2]-s.x[1])/P,2))
print('--- row0 blocks')
row0=[(1530,488.7),(1593.3,514.7),(1660,534.7),(1726.7,556.7),(1793,580),(1863,608)]
for (u,v) in row0:
    s=least_squares(lambda q:[proj(bx0,by0,hB,(-DX2,q[0],q[1]))[0]-u,proj(bx0,by0,hB,(-DX2,q[0],q[1]))[1]-v],[0,dP[2]],method='lm')
    print((u,v),np.round(s.x,0),'k=',round((dP[2]-s.x[1])/P,2))
