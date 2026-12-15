import cv2, numpy as np, os, glob
HERE=os.path.dirname(os.path.abspath(__file__)); SP=os.path.dirname(HERE)
def rd(p): return cv2.imdecode(np.fromfile(p,dtype=np.uint8),cv2.IMREAD_COLOR)
def wr(p,im,q=90):
    ok,b=cv2.imencode('.jpg',im,[cv2.IMWRITE_JPEG_QUALITY,q]); open(p,'wb').write(b.tobytes())
o=rd(os.path.join(SP,'frames','t26.jpg')); m=rd(os.path.join(HERE,'render','shot26.png'))
print(o.shape,m.shape)
def pair(name,x0,y0,x1,y1,z,vert=False):
    a=cv2.resize(o[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC)
    b=cv2.resize(m[y0:y1,x0:x1],None,fx=z,fy=z,interpolation=cv2.INTER_CUBIC)
    s=np.vstack([a,np.full((6,a.shape[1],3),40,np.uint8),b]) if vert else np.hstack([a,np.full((a.shape[0],6,3),40,np.uint8),b])
    wr(os.path.join(HERE,'s26_%s.jpg'%name),s); print(name,s.shape)
pair('full',0,0,1920,1080,0.5,vert=True)
pair('pull',480,240,700,520,2.6)
pair('blocks',960,560,1320,800,2.0,vert=True)
pair('screws',1000,600,1400,760,1.9,vert=True)
for nm,(x0,y0,x1,y1) in {'pull_face':(620,180,860,230),'arr_face':(1100,740,1300,760),'bg':(40,300,200,380),'block_front':(1053,630,1066,655),'pull_block_front':(558,290,574,316),'pull_end':(505,330,520,520)}.items():
    print(nm,'原片',np.median(o[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1],'模型',np.median(m[y0:y1,x0:x1].reshape(-1,3),axis=0)[::-1])
