# fit2exp2.py recipe.json fit.json：全图拟合结果 + 配方 → EXP JSON。基底 L1、L2、L3 按 100W，带灯自己的颜色
import json, sys
sys.path.insert(0, './tools/blender')
R = json.load(open(sys.argv[1]))
J = json.load(open(sys.argv[2]))
shot = dict(low=0.0)
for n, k in (('DOME', 'dome'), ('KEY', 'key'), ('FILL', 'fill'), ('SIDE', 'side'), ('TOP', 'top')):
    if n in J:
        shot[k] = J[n]['w']
        shot[k + '_tint'] = J[n]['col']
    else:
        shot[k] = 0.0
        shot[k + '_tint'] = [1, 1, 1]
R.setdefault('shot', {}).update(shot)
cm = R.setdefault('cm', {})
F = J['FADE']
cm['FOG'] = {k: F[k] for k in ('cu', 'cv', 'au', 'av', 'r0', 'r1', 'p')}
base_gold = (1.0, 0.78, 0.50)
if 'GOLD' in J:
    g = J['GOLD']
    cm['GOLD'] = dict(color=[b * c for b, c in zip(base_gold, g['col'])], strength=g['w'], strength_far=g['w'] * 0.3)
COL = {'L1': ('ShotLight_Label', (0.5, 0.93, 1.3)), 'L2': ('ShotLight_End', None), 'L3': ('ShotLight_Corridor', None)}
base_cols = {d['name']: d.get('color') for d in R.get('shot_lights', [])}
lights = []
DEF = {'ShotLight_End': (1.0, 0.9, 0.55), 'ShotLight_Corridor': (0.72, 1.0, 1.5)}
for n, (name, c0) in COL.items():
    if n in J:
        c0 = c0 or base_cols.get(name) or DEF[name]
        lights.append(dict(name=name, power=J[n]['w'] * 100, color=[b * c for b, c in zip(c0, J[n]['col'])]))
R['shot_lights'] = lights
print(json.dumps(R))
