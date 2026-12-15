#!/usr/bin/env bash
# 命令行截图：运行实验室舞台的某个镜头，输出 captures/<镜头名>.png，
# 再把对应金帧（左）和截图（右）拼成 captures/<镜头名>_vs.jpg（缩到 1280 宽）。
# 用法：tools/capture.sh <镜头名> [帧数]
#   帧数：截图前等待的帧数，默认 60，让次表面、泛光、景深稳定下来。
# 金帧取自镜头场景导出的 golden_frame；没有金帧时只出截图。
# 可用环境变量 GODOT 覆盖 Godot 控制台版的路径。
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-D:/work/Godot/Godot_v4.7.2-stable_win64_console.exe}"
COMPARE_WIDTH=1280

if [ $# -lt 1 ]; then
	echo "用法：tools/capture.sh <镜头名> [帧数]" >&2
	exit 2
fi
SHOT="$1"
FRAMES="${2:-60}"
SCENE="lab/shots/$SHOT.tscn"
[ -f "$SCENE" ] || { echo "找不到镜头：$SCENE" >&2; exit 2; }

# Godot 要 Windows 风格的绝对路径
ROOT="$(pwd -W 2>/dev/null || pwd)"
mkdir -p captures
OUT="captures/$SHOT.png"
rm -f "$OUT"

"$GODOT" --path "$ROOT" res://lab/lab.tscn -- --shot="$SHOT" --capture="$ROOT/$OUT" --frames="$FRAMES"
[ -f "$OUT" ] || { echo "截图失败：$OUT 没有生成" >&2; exit 1; }
echo "$OUT"

GOLDEN="$(sed -n 's/^golden_frame = "\(.*\)"$/\1/p' "$SCENE" | head -n 1)"
if [ -n "$GOLDEN" ] && [ -f "reference/frames/$GOLDEN" ]; then
	VS="captures/${SHOT}_vs.jpg"
	ffmpeg -v error -y -i "reference/frames/$GOLDEN" -i "$OUT" \
		-filter_complex "[0:v]scale=1920:1080[g];[1:v]scale=1920:1080[c];[g][c]hstack=inputs=2,scale=${COMPARE_WIDTH}:-2" \
		-q:v 3 "$VS"
	echo "$VS"
fi
