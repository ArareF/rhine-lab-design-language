# 端面沿 h 的剖面，和角上那条板面沿 x 的剖面：原片 vs 模型。profile.py 图...（每条 y 范围内取中值，减少压缩噪声）
import json, sys
import numpy as np, cv2
S=json.load(open("./tools/blender/shots/0026.json",encoding="utf-8"))
PL={(p['r'],p['k']):p for p in S['plates']}
K=np.array([[S['f_px'],0,960],[0,S['f_px'],540],[0,0,1]],float)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def uv(r,k,x,y,h):
    p=PL[(r,k)]
    q,_=cv2.projectPoints(np.array([[x+p['dx'],y+p['dy'],-h+p['dz']]],float),np.array(S['rvec'],float),np.array(S['tvec'],float),K,None)
    return q[0,0]
def samp(im,u,v):
    return cv2.getRectSubPix(im,(1,1),(float(u),float(v)))[0,0][::-1]
files=sys.argv[1:]
ims=[rd(f).astype(np.float32) for f in files]
ims=[cv2.resize(i,(1920,1080),interpolation=cv2.INTER_CUBIC) for i in ims]
HS=list(range(-12,175,12))
print('沿 h（端面 x=0），y 范围中值，L/R-G/G-B')
print('h      '+' '.join('%11d'%h for h in HS))
for r,k,ys in [(1,3,(150,400)),(1,5,(150,400)),(1,8,(150,400)),(1,5,(400,560))]:
    for f,im in zip(files,ims):
        row=[]
        for h in HS:
            vals=[]
            for y in range(ys[0],ys[1],20):
                u,v=uv(r,k,0,y,h)
                vals.append(samp(im,u,v))
            c=np.median(vals,axis=0); row.append('%3d %+3d %+3d'%(c.mean(),c[0]-c[1],c[1]-c[2]))
        print('r%dk%d y%d-%d %s'%(r,k,ys[0],ys[1],f[-12:-4]))
        print('       '+' '.join('%11s'%s for s in row))
print('角上板面 沿 x（h=150），y 范围中值：看方块左边那条')
XS=[-10,5,20,40,60,80,100,120,135,160,200,250,270,290,320,360,420,500]
print('x      '+' '.join('%11d'%x for x in XS))
for r,k,ys in [(1,3,(20,100)),(1,5,(20,100)),(1,8,(20,100)),(1,5,(140,300)),(1,5,(300,450))]:
    for f,im in zip(files,ims):
        row=[]
        for x in XS:
            vals=[]
            for y in range(ys[0],ys[1],10):
                u,v=uv(r,k,x,y,150); vals.append(samp(im,u,v))
            c=np.median(vals,axis=0); row.append('%3d %+3d %+3d'%(c.mean(),c[0]-c[1],c[1]-c[2]))
        print('r%dk%d y%d-%d %s'%(r,k,ys[0],ys[1],f[-12:-4]))
        print('       '+' '.join('%11s'%s for s in row))
