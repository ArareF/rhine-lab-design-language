#!/usr/bin/env bash
# key_scan.sh 目录 '配方' az,el,in,out ...：扫主光方向和锥角
SP="scratch"
PJ="."; BL="C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
LS="$PJ/tools/blender/solve/light_scan"
cd "$SP"; export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
d=$1; rec=$2; shift; shift
DK='{"dome":0,"key":1,"fill":0,"low":0,"side":0,"top":0,"tint":[1,1,1],"dome_tint":[1,1,1],"key_tint":[1,1,1],"fill_tint":[1,1,1],"side_tint":[1,1,1],"top_tint":[1,1,1]}'
for spec in "$@"; do
  az=${spec%%,*}; rest=${spec#*,}; el=${rest%%,*}; rest2=${rest#*,}; ain=${rest2%%,*}; aout=${rest2#*,}
  out="$SP/v5/$d/26_K_${az}_${el}_${ain}_${aout}.exr"
  if [ ! -f "$out" ]; then
    E="{$rec,\"shot\":$DK,\"box\":$DK,\"light\":{\"camera_bg\":0,\"front_color\":[0,0,0],\"key_az\":$az,\"key_el\":$el,\"key_in\":$ain,\"key_out\":$aout},\"floor\":0,\"shot_lights\":[]}"
    EXP="$E" "$BL" -b "$PJ/assets/local/cassette/cassette.blend" -P "$LS/exp3.py" -- --out "$out" --exr --scene Shot_0026 --clarity 0 --samples 64 --scale 50 2>&1 | grep -E "rror:" | head -2
  fi
  echo "== key az $az el $el in $ain out $aout"
  ./venv/Scripts/python.exe "$LS/fit_full.py" v5/$d --as "KEY=26_K_${az}_${el}_${ain}_${aout}.exr,$FITAS" $FITARGS 2>&1 | grep -E "RMS|DOME|KEY|FILL|SIDE|TOP|L 差" | cut -c1-110 | tr '\n' ';' | sed 's/权重//g; s/颜色//g'; echo
done
echo SCANDONE
