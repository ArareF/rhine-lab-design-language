import cv2,numpy as np
o=cv2.imread('seq/a_011.jpg').astype(np.float32)
c=cv2.imread('out/c_nofog.png').astype(np.float32)
bg=np.array([227,232,237],np.float32)
# 用整体色度无关的亮度估计（中值滤波压细节）
oL=cv2.GaussianBlur(o.mean(axis=2),(0,0),6); cL=cv2.GaussianBlur(c.mean(axis=2),(0,0),6); bL=bg.mean()
F=(oL-cL)/(bL-cL+8)
F=np.clip(F,-0.5,1.2)
# 抠掉叠加文字
mask=np.ones(F.shape,bool)
for (x,y,w,h) in [(40,100,320,140),(1560,930,330,50),(880,1010,180,60),(940,500,380,60),(70,460,20,120),(430,560,30,30),(935,590,985,20),(1295,465,25,25),(935,465,25,25),(1295,560,25,25),(935,560,25,25)]:
    mask[y:y+h,x:x+w]=False
F2=F.copy(); F2[~mask]=np.nan
print('grid F')
for y in range(0,1080,120):
    row=[]
    for x in range(0,1920,160):
        v=np.nanmedian(F2[y:y+120,x:x+160]); row.append('%5.2f'%v)
    print(y,' '.join(row))
cv2.imwrite('out/F2.jpg',cv2.resize(((np.nan_to_num(F2,nan=1.0)+0.5)/1.7*255).clip(0,255).astype(np.uint8),None,fx=0.5,fy=0.5))
