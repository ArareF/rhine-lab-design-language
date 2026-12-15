# 抽出盒正面的两维网格：L（R-B），原片 / 模型 / 差
import json, sys
import numpy as np, cv2
S=json.load(open('./tools/blender/shots/0026.json',encoding='utf-8'))
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
P=S['pulled']
def uv(x,y,h):
    q,_=cv2.projectPoints(np.array([[x+P['dx'],y+P['dy'],-h+P['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
files=sys.argv[1:]
ims=[cv2.resize(rd(f),(1920,1080),interpolation=cv2.INTER_CUBIC).astype(np.float32) for f in files]
XS=[30,80,140,220,300,420,600,1000,1400,1800,2200,2500,2700,2800,2880,2950,2985]
YS=[60,120,180,240,300,380,460,540,620]
print('正面 h=150，行 y，列 x（模型减原片的 L）；原片行在前')
print('      '+' '.join('%5d'%x for x in XS))
for y in YS:
    vals=[]
    for im in ims:
        vals.append([cv2.getRectSubPix(im,(3,3),tuple(float(a) for a in uv(x,y,150))).mean() for x in XS])
    print('y%4d '%y+' '.join('%5.0f'%v for v in vals[0]))
    for v2 in vals[1:]:
        print('      '+' '.join('%+5.0f'%(b-a) for a,b in zip(vals[0],v2)))
