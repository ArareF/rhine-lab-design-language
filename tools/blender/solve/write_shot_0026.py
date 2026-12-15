import os,sys,json
SP=os.path.dirname(os.path.abspath(__file__))
PROJ='.'; sys.path.insert(0,PROJ+'/tools/blender')
import numpy as np, cv2
import cassette_layout as L
C=json.load(open(SP+'/out/cam26.json'))
rv,tv,f=np.array(C['rv']),np.array(C['tv']),C['f']; dP=np.array(C['dP'])
P=257.0; RS=3298.0
# 每盒偏移（PC，相对阵列盒 A 的摆放）：dX 排距，dY 向下为正，dZ 朝盒背为正
row1=C['row1']
plates=[]
def dy1(k): return -729.0+97.3*abs(k)
def dy2(k): return -118.0+61.0*abs(k)
meas2={0:-113,1:-80,2:-14,3:50,4:115,5:181,6:242,7:312,8:364,9:420,10:481,11:536,12:593,13:646,14:707,15:739}
meas0={9:409,10:482,11:530,12:585,13:645,14:721}
kmin,kmax=-20,26
for k in range(kmin,kmax+1):
    if k==0: continue
    if str(k) in row1: y=row1[str(k)][0]
    else: y=dy1(k)
    plates.append(dict(r=1,k=k,dx=0.0,dy=y,dz=float(dP[2]-k*P)))
for k in range(kmin,kmax+1):
    plates.append(dict(r=2,k=k,dx=-RS,dy=float(meas2.get(k,dy2(k))),dz=float(dP[2]-k*P)))
    plates.append(dict(r=0,k=k,dx=RS,dy=float(meas0.get(k,dy2(k))),dz=float(dP[2]-k*P)))
    plates.append(dict(r=3,k=k,dx=-2*RS,dy=float(150+48*abs(k)),dz=float(dP[2]-k*P)))
    plates.append(dict(r=-1,k=k,dx=2*RS,dy=float(150+48*abs(k)),dz=float(dP[2]-k*P)))
shot=dict(frame_s=26.0,f_px=f,cx=960,cy=540,rvec=rv.tolist(),tvec=tv.tolist(),pulled=dict(dx=float(dP[0]),dy=float(dP[1]),dz=float(dP[2])),pitch=P,row_spacing=RS,plates=plates)
json.dump(shot,open(PROJ+'/tools/blender/shots/0026.json','w',encoding='utf-8'),indent=0)
print(len(plates))
