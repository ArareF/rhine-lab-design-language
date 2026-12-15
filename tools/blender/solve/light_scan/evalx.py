# 紧凑对比：一行一个量点，原片值 + 各实验减原片。evalx.py 图...
import json, os, sys
import numpy as np, cv2
sys.path.insert(0,'./tools/blender/solve/light_scan')
import probes3 as P
SP='scratch'
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
PL={(p['r'],p['k']):p for p in S['plates']}; PL[('pull',0)]=S['pulled']
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def uv(r,k,x,y,h):
    p=PL[(r,k)]
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy'],-h+p['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
o=P.rd(P.FR['26'])
ms=[cv2.resize(P.rd(a),(1920,1080),interpolation=cv2.INTER_CUBIC) for a in sys.argv[1:]]
def smp(im,u,v,r=2):
    u,v=int(u),int(v)
    return np.median(im[v-r:v+r+1,u-r:u+r+1].reshape(-1,3),axis=0)[::-1]
PTS={}
R={'p_face':(620,180,860,230),'p_end':(505,330,520,520),'p_block':(558,290,574,316),'p_label':(628,352,640,362),'deep':(1100,740,1300,760),'a_block':(1053,630,1066,655),'bg':(40,300,200,380),'scrA':(1090,640,1210,660),'scrB':(1230,620,1350,640),'mid':(1400,430,1600,470),'ll_warm':(60,800,240,900),'ll_end':(250,640,300,780)}
EXT={}
for n,(x,y) in dict(pin_a=(1400,300),pin_b=(2000,300),pin_c=(2600,300),pin_d=(2600,640)).items(): EXT[n]=uv('pull',0,x,y,150)
EXT['p_blktop']=uv('pull',0,200,0,120)
for k in (1,2,3,5,8,12):
    EXT['teeth_k%d'%k]=uv(1,k,0,250,50)
for k in (1,2,3,5,8):
    EXT['tlow_k%d'%k]=uv(1,k,0,450,50)
for k in (1,3,5,8):
    EXT['band2_k%d'%k]=uv(1,k,0,250,110)
for k in (2,4,6,8):
    EXT['top_k%d'%k]=uv(1,k,1200,0,75)
    EXT['faceA_k%d'%k]=uv(1,k,800,60,150)
for k in (1,3,5):
    EXT['faceB_k%d'%k]=uv(1,k,120,400,150)
for k in (1,2,3,5,8):
    EXT['btop_k%d'%k]=uv(1,k,200,0,120)
    EXT['bfrt_k%d'%k]=uv(1,k,200,60,145)
fmt=lambda d,rb:'%+4d%+4d%+4d/%2d'%(d[0],d[1],d[2],rb)
print('%-9s %-16s '%('point','orig R,G,B /RB')+' '.join('%-15s'%os.path.basename(a).split('.')[0] for a in sys.argv[1:]))
for n,(x0,y0,x1,y1) in R.items():
    a=np.median(o[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]
    row=[]
    for m in ms:
        b=np.median(m[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]; row.append(fmt(b-a,b[0]-b[2]))
    print('%-9s (%3d,%3d,%3d) %2d  '%(n,*a,a[0]-a[2])+' '.join(row))
for n,(u,v) in EXT.items():
    a=smp(o,u,v); row=[]
    for m in ms:
        b=smp(m,u,v); row.append(fmt(b-a,b[0]-b[2]))
    print('%-9s (%3d,%3d,%3d) %2d  '%(n,*a,a[0]-a[2])+' '.join(row))
