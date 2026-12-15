# 第四轮紧凑评估：eval4.py 前缀 [帧...]，读 scratchpad/v3/前缀_帧.png：量点差、单层和深处的暖度、校正盒面差 P5-P95
import sys, json, os
sys.path.insert(0,'./tools/blender/solve/light_scan')
import numpy as np, cv2, probes3 as P
SP='scratch'
pre=sys.argv[1]; frs=sys.argv[2:] or ['28','31','26']
def lin(c):
    c=np.asarray(c,float)/255
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def rect(k,im,W=900,H=600):
    src=np.float32([P.proj(k,(x,y,150)) for x,y in ((0,0),(3000,0),(3000,2000),(0,2000))])
    dst=np.float32([[0,0],[W,0],[W,H],[0,H]])
    return cv2.warpPerspective(im,cv2.getPerspectiveTransform(src,dst),(W,H),flags=cv2.INTER_AREA)
store={}
for k in frs:
    mp=f'{SP}/v3/{pre}_{k}.png'
    r=P.measure(k,mp)
    a={n:v[0] for n,v in r.items()}; b={n:v[1] for n,v in r.items()}
    store[k]=(a,b)
    if k=='26':
        print(k,' '.join('%s %+.0f,%+.0f,%+.0f/%d(%d)'%(n.replace('pull_','p_'),*(b[n]-a[n]),b[n][0]-b[n][2],a[n][0]-a[n][2]) for n in r if n!='bg'))
    else:
        d=lambda n:b[n].mean()-a[n].mean()
        c=lambda v,n,m:v[n].mean()-v[m].mean()
        print(k,'cov %+.0f %+.0f %+.0f | bord %+.0f blk %+.0f lab %+.0f ring %+.0f hole %+.0f sh %+.0f | end %+.0f %+.0f top %+.0f %+.0f | RB cov %d %d %d(8) bd %d(11) lab %d(15) blk %d(33) | c-bg %.0f(%.0f) c-bd %.0f(%.0f) c-lb %.0f(%.0f) h-r %.0f(%.0f)'%(
          d('cover_R'),d('cover_LL'),d('cover_LR'),d('border'),d('block'),d('label'),d('ring'),d('hole'),d('shole'),d('end_b'),d('end_c'),d('top_b'),d('top_c'),
          b['cover_R'][0]-b['cover_R'][2],b['cover_LL'][0]-b['cover_LL'][2],b['cover_LR'][0]-b['cover_LR'][2],b['border'][0]-b['border'][2],b['label'][0]-b['label'][2],b['block'][0]-b['block'][2],
          c(b,'cover_R','bg'),c(a,'cover_R','bg'),c(b,'cover_R','border'),c(a,'cover_R','border'),c(b,'cover_R','label'),c(a,'cover_R','label'),c(b,'hole','ring'),c(a,'hole','ring')))
        o=P.rd(P.FR[k]); m=cv2.resize(P.rd(mp),(o.shape[1],o.shape[0]),interpolation=cv2.INTER_CUBIC)
        ol=cv2.GaussianBlur(rect(k,o),(0,0),6); ml=cv2.GaussianBlur(rect(k,m),(0,0),6)
        dl=ml.mean(axis=2)-ol.mean(axis=2)
        mask=(ol.mean(axis=2)>205).astype(np.uint8); mask=cv2.erode(mask,np.ones((15,15),np.uint8)).astype(bool)
        print('   校正盒面差 中值 %.1f P5 %.1f P95 %.1f'%(np.median(dl[mask]),np.percentile(dl[mask],5),np.percentile(dl[mask],95)))
if '26' in store and any(k in store for k in ('28','31')):
    k0='28' if '28' in store else '31'
    bg=np.log(lin((235,230,226))[0]/lin((235,230,226))[2])
    a6,b6=store['26']; a8,b8=store[k0]
    lr=lambda c:np.log(lin(c)[0]/lin(c)[2])
    print('暖度比 ln(R/B) 单层/深处: 原片 %.3f/%.3f 模型 %.3f/%.3f；扣世界后倍数 原片 %.1f 模型 %.1f'%(lr(a8['cover_R']),lr(a6['arr_deep']),lr(b8['cover_R']),lr(b6['arr_deep']),(lr(a6['arr_deep'])-bg)/max(lr(a8['cover_R'])-bg,1e-3),(lr(b6['arr_deep'])-bg)/max(lr(b8['cover_R'])-bg,1e-3)))
    lg=lambda c:np.log(lin(c)[0]/lin(c)[1]); gb=lambda c:np.log(lin(c)[1]/lin(c)[2])
    print('深处 ln(R/G) %.2f(%.2f) ln(G/B) %.2f(%.2f)'%(lg(b6['arr_deep']),lg(a6['arr_deep']),gb(b6['arr_deep']),gb(a6['arr_deep'])))
