from enh import *
fs=frames('b')
idx=[25,28,31,34,36,38,40,42,44,46]
H=np.load(SP+'/out/H.npy',allow_pickle=True).item()
base=cv2.imread(fs[25])
def G(im):
    g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY)
    g=cv2.createCLAHE(3.0,(8,8)).apply(g)
    return cv2.GaussianBlur(g,(0,0),1.2).astype(np.float32)
Gb=G(base)
# 配准蒙版：盒面范围，排除卷盘（有视差）、叠加文字、底部字幕
M=np.zeros((1080,1920),np.uint8)
cv2.rectangle(M,(445,345),(1445,1005),255,-1)
cv2.circle(M,(860,680),215,0,-1); cv2.circle(M,(1172,568),140,0,-1)
cv2.rectangle(M,(880,1010),(1060,1070),0,-1)
crit=(cv2.TERM_CRITERIA_EPS|cv2.TERM_CRITERIA_COUNT,300,1e-7)
Hr={25:np.eye(3)}
for i in idx[1:]:
    im=cv2.imread(fs[i])
    # 把基帧当模板，估计 warp：基帧坐标 → 帧 i 坐标（inverse map）
    W0=np.linalg.inv(H[i]).astype(np.float32)
    W0=W0/W0[2,2]
    try:
        cc,W=cv2.findTransformECC(Gb,G(im),W0,cv2.MOTION_HOMOGRAPHY,crit,M,5)
    except cv2.error as e:
        print('ECC fail',i,e); W=W0; cc=-1
    Hr[i]=np.linalg.inv(W)
    # 残差：盒面四角移动量
    c=np.float32([[441,339],[1453,339],[1446,1010],[447,1009]]).reshape(-1,1,2)
    a=cv2.perspectiveTransform(cv2.perspectiveTransform(c,np.linalg.inv(H[i])),Hr[i])
    print(i,'cc',round(float(cc),4),'corner shift',np.round(np.linalg.norm((a-c).reshape(-1,2),axis=1),2))
np.save(SP+'/out/Hr.npy',Hr,allow_pickle=True)
