# 用多处盒面特征估计 33s↔35s 盒面平面的残余单应，再量卷盘相对盒面的真实视差
import numpy as np, cv2, runpy, sys, os
g=runpy.run_path('parallax_clear.py') if False else None
exec(open('parallax_clear.py',encoding='utf-8').read().split("W={ '对照·标签'")[0])
CTRL=[(400,240,640,400),(640,240,880,400),(400,400,640,560),(640,400,880,560),
 (950,30,1300,200),(1300,30,1650,200),(1650,30,2000,200),(2000,30,2350,200),(2350,30,2700,200),
 (1950,140,2350,260),(2350,140,2750,260),(700,140,1100,260),(1100,140,1500,260),
 (2780,20,3000,240),(20,1780,240,2000),(90,0,320,160),
 (2700,300,2950,700),(2700,700,2950,1100),(2700,1100,2950,1500),(2700,1500,2950,1900),
 (1950,1620,2300,1800),(2300,1620,2560,1800),
 (700,1800,1100,1950),(1100,1800,1500,1950),(1500,1800,1900,1950),
 (50,850,260,1150),(50,1150,260,1450),(50,1450,260,1750),(580,1620,700,1720),
 (0,300,120,800),(0,800,120,1300),(0,1300,120,1800)]
pts=[]
for b in CTRL:
    dx,dy,ncc=match(b,search=40)
    cx,cy=(b[0]+b[2])/2,(b[1]+b[3])/2
    pts.append((cx,cy,dx,dy,ncc))
    print('窗 (%4d,%4d) shift (%6.1f,%6.1f) NCC %.2f'%(cx,cy,dx,dy,ncc))
pts=np.array(pts)
good=pts[pts[:,4]>0.6]
print('可用对照',len(good))
src=np.float32(good[:,:2]); dst=np.float32(good[:,:2]+good[:,2:4])
Hm,inl=cv2.findHomography(src,dst,cv2.RANSAC,6.0)
print('RANSAC 内点',int(inl.sum()),'/',len(good))
res=cv2.perspectiveTransform(src.reshape(-1,1,2),Hm).reshape(-1,2)-dst
print('内点残差 RMS %.1f PC'%np.sqrt((res[inl.ravel()>0]**2).sum(axis=1).mean()))
for b in [(1830,330,2510,1010),(1830,330,2510,670),(700,420,1800,1000),(700,450,1250,1500),(450,700,720,1260)]:
    dx,dy,ncc=match(b,search=70)
    cx,cy=(b[0]+b[2])/2,(b[1]+b[3])/2
    q=cv2.perspectiveTransform(np.float32([[[cx,cy]]]),Hm)[0,0]-np.array([cx,cy])
    rx,ry=dx-q[0],dy-q[1]
    p=pred(cx,cy); hs=sorted(p); xs=[p[h][0] for h in hs]; ys=[p[h][1] for h in hs]
    print('(%4d,%4d) 实测 (%6.1f,%6.1f) NCC %.2f | 盒面残余 (%5.1f,%5.1f) | 相对盒面 (%6.1f,%6.1f) → h(x)≈%.0f h(y)≈%.0f'%(cx,cy,dx,dy,ncc,q[0],q[1],rx,ry,np.interp(rx,xs,hs),np.interp(ry,ys,hs)))
