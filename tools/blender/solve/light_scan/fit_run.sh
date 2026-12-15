#!/usr/bin/env bash
# wrun.sh 名字 '{配方}' [fit_full 参数...]：渲基底（含 L2、L3），解全图，真渲复核
SP="scratch"
PJ="."; LS="$PJ/tools/blender/solve/light_scan"; BL="C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
cd "$SP"; export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
n=$1; rec=$2; shift; shift
mkdir -p v5/$n
echo "$rec" > v5/$n/recipe.json
LIGHTSET=${LIGHTSET:-DOME,KEY,FILL,SIDE,TOP,L1,L2,L3,GOLD}
./venv/Scripts/python.exe "$LS/basis.py" "$SP/v5/$n" "$rec" 26 --scale 50 --spp 64 --only "B0,$LIGHTSET" | tail -1 > /dev/null
cp -n v5/a2/26_A.exr v5/$n/26_A.exr
echo "=== $n"
./venv/Scripts/python.exe "$LS/fit_full.py" v5/$n --lights "$LIGHTSET" --probe 20 --col 0.7,1.4 --json v5/$n/fit.json --out v5/$n/pred.jpg --grid "$@" 2>&1 | cut -c1-500
./venv/Scripts/python.exe v5/fit2exp2.py v5/$n/recipe.json v5/$n/fit.json > v5/$n/exp.json
EXP="$(cat v5/$n/exp.json)" "$BL" -b "$PJ/assets/local/cassette/cassette.blend" -P "$LS/exp3.py" -- --out "$SP/v5/$n/r.png" --scene Shot_0026 --clarity 0 --samples 128 2>&1 | grep -E "rror:|Traceback" | head -3
./venv/Scripts/python.exe "$LS/eval5.py" v5/$n/r.png v5/$n/r | cut -c1-120
./venv/Scripts/python.exe check/v5/evalx.py v5/$n/r.png | cut -c1-50
./venv/Scripts/python.exe check/v5/teeth.py v5/$n/r.png | head -12 | cut -c1-90
echo RUNDONE
