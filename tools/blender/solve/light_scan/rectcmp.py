# 把 28s、31s 的原片和模型都校正到盒面（3000×2000 PC → 900×600 像素），看全盒面的系统差：同时输出 3 倍对比度版和差值热图，并打印横纵剖面
import cv2, numpy as np, json, sys
S=sys.argv[1]
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=90):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
H=json.load(open(r'.\tools\blender\shots\holdout.json',encoding='utf-8'))
FR={'28':S+'/frames/t28.jpg','31':r'.\reference\frames\pv_0031.png'}
W,Ht=900,600
def proj(k,P):
    h=H[k]; f=h['f_px']; K=np.array([[f,0,960],[0,f,540],[0,0,1]],float)
    p,_=cv2.projectPoints(np.array([P],float),np.array(h['rvec'],float),np.array(h['tvec'],float),K,None)
    return p[:,0,:]
rows=[]
for k in ('28','31'):
    src=np.float32(proj(k,[[0,0,-150],[3000,0,-150],[3000,2000,-150],[0,2000,-150]]))
    dst=np.float32([[0,0],[W,0],[W,Ht],[0,Ht]])
    M=cv2.getPerspectiveTransform(src,dst)
    o=cv2.warpPerspective(rd(FR[k]),M,(W,Ht),flags=cv2.INTER_AREA).astype(np.float32)
    m=cv2.warpPerspective(rd(S+'/check/v2/render/h%s.png'%k),M,(W,Ht),flags=cv2.INTER_AREA).astype(np.float32)
    # 31s 掩掉对角线：原片比周围暗太多的像素
    ol=cv2.GaussianBlur(o,(0,0),6); ml=cv2.GaussianBlur(m,(0,0),6)
    d=ml.mean(axis=2)-ol.mean(axis=2)
    dw=(ml[...,2]-ml[...,0])-(ol[...,2]-ol[...,0])
    def stretch(a,lo=190,hi=250):
        return np.clip((a-lo)/(hi-lo)*255,0,255).astype(np.uint8)
    hm=np.zeros((Ht,W,3),np.uint8); dd=np.clip(d/12,-1,1)
    hm[...,2]=(255*np.clip(dd,0,1)).astype(np.uint8); hm[...,0]=(255*np.clip(-dd,0,1)).astype(np.uint8)
    rows.append(np.hstack([stretch(o),np.full((Ht,8,3),40,np.uint8),stretch(m)]))
    rows.append(np.hstack([hm,np.full((Ht,8,3),40,np.uint8),hm]))
    print('== %s 校正后 全盒面 L 差：中值 %.1f P5 %.1f P95 %.1f；R-B 差：中值 %.1f P5 %.1f P95 %.1f'%(k,np.median(d),np.percentile(d,5),np.percentile(d,95),np.median(dw),np.percentile(dw,5),np.percentile(dw,95)))
    # 横向剖面：y=1850 PC 和 y=120 PC 附近（无卷盘）
    for yp in (120,1000,1880):
        yi=int(yp/2000*Ht)
        xs=[60,150,300,450,600,750,840]
        print(' y=%4d'%yp,' '.join('x%4d o%5.1f m%5.1f'%(x/W*3000,ol[yi,x].mean(),ml[yi,x].mean()) for x in xs))
    for xp in (100,1500,2850):
        xi=int(xp/3000*W)
        ys=[30,100,200,300,400,500,570]
        print(' x=%4d'%xp,' '.join('y%4d o%5.1f m%5.1f'%(y/Ht*2000,ol[y,xi].mean(),ml[y,xi].mean()) for y in ys))
wr(S+'/check/v4/rect_cmp.jpg',cv2.resize(np.vstack(rows),None,fx=0.62,fy=0.62,interpolation=cv2.INTER_AREA),90)
