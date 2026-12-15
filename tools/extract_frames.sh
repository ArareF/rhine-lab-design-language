#!/usr/bin/env bash
# 从原片抽取金帧到 reference/frames/（本地使用，不进仓库）。
# 用法：tools/extract_frames.sh  —— 抽取 docs/PV-MAP.md 金帧表里的全部帧
#       tools/extract_frames.sh 98.0 pv_0138  —— 抽取单帧
set -euo pipefail
cd "$(dirname "$0")/.."
SRC="../原版视频.mp4"
OUT="reference/frames"
mkdir -p "$OUT"; [ -f "$OUT/.gdignore" ] || : > "$OUT/.gdignore"
grab() { ffmpeg -v error -y -ss "$1" -i "$SRC" -frames:v 1 "$OUT/$2.png"; echo "$OUT/$2.png"; }
if [ $# -eq 2 ]; then grab "$1" "$2"; exit 0; fi
# 金帧表：秒数 文件名（与 docs/PV-MAP.md 保持一致）
while read -r t n; do grab "$t" "$n"; done <<'LIST'
24.0 pv_0024
26.0 pv_0026
31.0 pv_0031
33.0 pv_0033
98.0 pv_0138
LIST
