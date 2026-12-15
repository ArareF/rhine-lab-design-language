# 生成标签贴图（照原片描的，输出到 assets/local/cassette/label.png）。
# 用法：python tools/blender/label_texture.py
# 版式数字来自 cassette_layout.LABEL_ITEMS（PC 单位），每 PC 4 像素。字体用本机 Bahnschrift 近似。
import os, sys, math
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cassette_layout as L

PX = 4.0
OUT = os.path.join(HERE, '..', '..', 'assets', 'local', 'cassette', 'label.png')
FONT = 'C:/Windows/Fonts/bahnschrift.ttf'
INK = (38, 36, 33, 255)
GREY = (150, 148, 142, 255)
PAPER = (226, 216, 203, 255)

la = L.LABEL
x0, y0 = la['x0'], la['y0']
W, H = int((la['x1'] - x0) * PX), int((la['y1'] - y0) * PX)
img = Image.new('RGBA', (W, H), PAPER)
d = ImageDraw.Draw(img)

def px(x, y):
    return ((x - x0) * PX, (y - y0) * PX)

def font(size, variation='Bold'):
    f = ImageFont.truetype(FONT, int(size))
    try:
        f.set_variation_by_name(variation)
    except Exception as e:
        print('字体变体不可用:', variation, e)
    return f

def fit_text(text, box, fill, variation='Bold', slab_i=False, slash_zero=False):
    # 逐字排版，把字高和总宽都对到量出来的方框
    bx0, by0 = px(box['x0'], box['y0'])
    bx1, by1 = px(box['x1'], box['y1'])
    cap = by1 - by0
    f = font(cap / 0.72, variation)
    # 量实际字高后修正一次
    b = f.getbbox('H')
    f = font(cap / 0.72 * cap / (b[3] - b[1]), variation)
    b = f.getbbox('H')
    adv = [f.getlength(c) for c in text]
    total = sum(adv)
    target = bx1 - bx0
    scale = target / total
    # 先按字宽缩放到一张临时图再贴
    x = bx0
    for c, a in zip(text, adv):
        cw = max(1, int(a * scale))
        tmp = Image.new('RGBA', (int(a) + 8, int(cap * 1.6)), (0, 0, 0, 0))
        td = ImageDraw.Draw(tmp)
        td.text((2, -b[1] + cap * 0.2), c, font=f, fill=fill)
        tmp = tmp.resize((cw + 4, tmp.height), Image.LANCZOS)
        img.alpha_composite(tmp, (int(x), int(by0 - cap * 0.2)))
        if slab_i and c == 'I':
            bar = cap * 0.13
            cx = x + cw * 0.5
            hw = cw * 0.62
            d.rectangle([cx - hw, by0, cx + hw, by0 + bar], fill=fill)
            d.rectangle([cx - hw, by1 - bar, cx + hw, by1], fill=fill)
        if slash_zero and c == '0':
            cx = x + cw * 0.5
            cy = (by0 + by1) * 0.5
            d.line([cx - cw * 0.16, cy + cap * 0.2, cx + cw * 0.16, cy - cap * 0.2], fill=fill, width=int(cap * 0.09))
        x += a * scale

it = L.LABEL_ITEMS
fit_text(it['title']['text'], it['title'], INK, 'Bold', slab_i=True)
fit_text(it['sub']['text'], it['sub'], GREY, 'SemiBold')
fit_text(it['info']['text'], it['info'], INK, 'SemiBold', slab_i=True)
fit_text(it['no']['text'], it['no'], (60, 57, 53, 255), 'Bold', slash_zero=True)

# 黑条：前段实心，后段点阵 + 星号
bar = it['bar']
bx0, by0 = px(bar['x0'], bar['y0'])
bx1, by1 = px(bar['x1'], bar['y1'])
bm = px(bar['solid_to'], bar['y0'])[0]
d.rectangle([bx0, by0, bm, by1], fill=INK)
d.rectangle([bm, by0, bx1, by1], fill=(108, 104, 96, 255))
for i in range(3):
    cx = bm + (bx1 - bm) * (0.2 + 0.3 * i)
    cy = (by0 + by1) * 0.5
    r = (by1 - by0) * 0.2
    for k in range(5):
        a = math.radians(90 + 72 * k)
        d.line([cx, cy, cx + r * math.cos(a), cy - r * math.sin(a)], fill=(235, 233, 226, 255), width=int(r * 0.5))

# 细线
for key, w in (('rule1', 1.1), ('rule2', 0.8), ('rule3', 1.0)):
    r = it[key]
    a = px(r['x0'], r['y'])
    b = px(r['x1'], r['y'])
    d.line([a, b], fill=(90, 88, 82, 255), width=max(1, int(w * PX)))

# 竖分隔线
dx = px(it['divider_x'], y0)[0]
d.line([dx, 0, dx, H], fill=(205, 203, 197, 255), width=int(0.8 * PX))

# Logo：无限符（左 +、右 −）
lo = it['logo']
lx0, ly0 = px(lo['x0'], lo['y0'])
lx1, ly1 = px(lo['x1'], lo['y1'])
lw, lh = lx1 - lx0, ly1 - ly0
sw = lh * 0.15
r = lh * 0.5 - sw * 0.5
cl = (lx0 + r + sw * 0.5, (ly0 + ly1) * 0.5)
cr = (lx1 - r - sw * 0.5, (ly0 + ly1) * 0.5)
def arc_pts(c, r, a0, a1, n=48):
    return [(c[0] + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), c[1] - r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
pts = arc_pts(cl, r, 45, 315) + arc_pts(cr, r, 135, -135)
pts.append(pts[0])
d.line(pts, fill=(52, 50, 46, 255), width=int(sw), joint='curve')
pl = lh * 0.17
pw = int(lh * 0.09)
d.line([cl[0] - pl, cl[1], cl[0] + pl, cl[1]], fill=(52, 50, 46, 255), width=pw)
d.line([cl[0], cl[1] - pl, cl[0], cl[1] + pl], fill=(52, 50, 46, 255), width=pw)
d.line([cr[0] - pl, cr[1], cr[0] + pl, cr[1]], fill=(52, 50, 46, 255), width=pw)
fit_text(it['logo_cap']['text'], it['logo_cap'], (120, 118, 112, 255), 'Regular')

os.makedirs(os.path.dirname(OUT), exist_ok=True)
img.convert('RGB').save(OUT)
print('saved', os.path.abspath(OUT), img.size)
