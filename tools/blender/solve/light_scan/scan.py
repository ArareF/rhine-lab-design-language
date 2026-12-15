# 方向和散射密度扫描：对每组参数低采样渲染，比较探针亮度的相对关系（先去掉全局增益）
import os, sys, json, subprocess, cv2, numpy as np
SP = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BL = 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe'
PROJ = '.'


def rd(p):
    return cv2.imdecode(np.fromfile(p, dtype=np.uint8), cv2.IMREAD_COLOR)


o = rd(os.path.join(SP, 'frames', 't26.jpg'))
R = {'pull_face': (620, 180, 860, 230), 'pull_end': (505, 330, 520, 520), 'pull_block': (558, 290, 574, 316),
     'arr_face': (1100, 740, 1300, 760), 'arr_block': (1053, 630, 1066, 655), 'arr_end': (998, 660, 1010, 720), 'arr_top': (1090, 575, 1100, 580),
     'gap': (1056, 680, 1066, 720), 'k<0 end': (240, 470, 262, 560), 'k<0 gap': (215, 480, 232, 560)}


def lin(c):
    c = np.asarray(c, float) / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def med(im, r):
    x0, y0, x1, y1 = r
    return np.median(im[y0:y1, x0:x1].reshape(-1, 3), axis=0)[::-1]


T = {k: lin(med(o, r)).mean() for k, r in R.items()}


def run(name, P, scale=50, spp=48):
    out = os.path.join(SP, 'lt', name + '.png')
    subprocess.run([BL, '-b', PROJ + '/assets/local/cassette/cassette.blend', '-P', os.path.join(SP, 'lt', 'exp_light.py'), '--', json.dumps(P), out, str(scale), str(spp)], capture_output=True)
    m = rd(out)
    m = cv2.resize(m, (o.shape[1], o.shape[0]), interpolation=cv2.INTER_CUBIC)
    v = {k: lin(med(m, r)).mean() for k, r in R.items()}
    d = np.array([np.log(v[k] / T[k]) for k in R])
    use = np.array(['block' not in k for k in R])
    gain = d[use].mean()
    res = d - gain
    rb = {k: round(float(med(m, r)[0] - med(m, r)[2])) for k, r in R.items()}
    return np.sqrt((res[use] ** 2).mean()), np.exp(-gain), {k: round(float(x), 2) for k, x in zip(R, res)}, rb


if __name__ == '__main__':
    specs = json.loads(sys.argv[1])
    for name, P in specs.items():
        rms, g, res, rb = run(name, P)
        print('%-14s rms %.3f gain %.2f ' % (name, rms, g) + ' '.join('%s:%+.2f' % (k.replace('_', ''), x) for k, x in res.items()) + ' | RB pf%d af%d gap%d' % (rb['pull_face'], rb['arr_face'], rb['gap']), flush=True)
