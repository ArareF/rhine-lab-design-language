import cv2, numpy as np, os, sys
HERE=os.path.dirname(os.path.abspath(__file__)); SP = 'scratch'
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=88):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
o=rd(os.path.join(SP,'frames','t26.jpg')); m=rd(sys.argv[1])
fmt=lambda c:'(%3d,%3d,%3d) L%5.1f R-B%3d'%(c[0],c[1],c[2],c.mean(),c[0]-c[2])
R={'抽出盒板面':(620,180,860,230),'抽出盒端面':(505,330,520,520),'抽出盒方块':(558,290,574,316),'抽出盒标签':(628,352,640,362),'阵列深处板面':(1100,740,1300,760),'阵列方块':(1053,630,1066,655),'背景':(40,300,200,380),
 '螺丝端板面A':(1090,640,1210,660),'螺丝端板面B':(1230,620,1350,640),'中景板面':(1400,430,1600,470),'左下暖区':(60,800,240,900),'左下端面':(250,640,300,780)}
for n,(x0,y0,x1,y1) in R.items():
    a=np.median(o[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]; b=np.median(m[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1]
    print(f'{n:8s}',fmt(a),'|',fmt(b),'| 差',(b-a).astype(int).tolist())
wr(sys.argv[2],np.vstack([cv2.resize(o,None,fx=0.6,fy=0.6,interpolation=cv2.INTER_AREA),np.full((6,1152,3),40,np.uint8),cv2.resize(m,None,fx=0.6,fy=0.6,interpolation=cv2.INTER_AREA)]))
