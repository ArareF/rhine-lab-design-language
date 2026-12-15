# 阵列端面（齿）随 k 的亮度和 R−B：第 1 排 k=1…14，第 2 排 k=1…6（如果在画内）。teeth.py 图...
import json, sys
import numpy as np, cv2
SP='scratch'
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
PL={(p['r'],p['k']):p for p in S['plates']}
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def uv(r,k,x,y,h):
    p=PL[(r,k)]
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy'],-h+p['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
o=rd(SP+'/frames/t26.jpg')
ms=[cv2.resize(rd(a),(1920,1080),interpolation=cv2.INTER_CUBIC) for a in sys.argv[1:]]
def smp(im,u,v,r=1):
    u,v=int(u),int(v)
    return np.median(im[v-r:v+r+1,u-r:u+r+1].reshape(-1,3),axis=0)[::-1]
for lab,(y,h) in {'y250 h50':(250,50),'y450 h50':(450,50),'y250 h110':(250,110)}.items():
    print(lab)
    for r,ks in ((1,(1,2,3,4,5,6,8,10,12,14)),(2,(0,1,2,3,4,5,6,8,10))):
        for nm,im in [('o',o)]+[('m%d'%i,m) for i,m in enumerate(ms)]:
            row=[]
            for k in ks:
                if (r,k) not in PL: row.append('   -  '); continue
                u,v=uv(r,k,0,y,h)
                if not(2<=u<1918 and 2<=v<1078): row.append('   -  '); continue
                a=smp(im,u,v); row.append('%3d/%-2d'%(a.mean(),a[0]-a[2]))
            print(' r%d %-3s'%(r,nm),' '.join(row))
print('ks r1',(1,2,3,4,5,6,8,10,12,14),'r2',(0,1,2,3,4,5,6,8,10))
