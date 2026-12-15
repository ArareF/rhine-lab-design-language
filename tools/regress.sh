#!/usr/bin/env bash
# 回归截图：整理代码前后各截一套，逐张比，确认画面没变。
# 用法：
#   tools/regress.sh capture <目录>          截一套：全片串联按原片秒数抽帧（film/），每个镜头单独截一张（shots/）
#   tools/regress.sh compare <目录A> <目录B>  逐张比 A、B：逐像素相同的不打印；差得极少的标"抖动内"；
#                                            其余标"不同"，有"不同"或缺图就以非零退出
# 目录建议放在 captures/regress/ 下（不进仓库）。
# 截图时 Godot 带 --fixed-fps：每帧走固定的时间步长，不看真实时间。颗粒、磨砂的抖动、按时间走的镜头
# 都只由"第几帧"决定，同一份代码截两次绝大多数图逐像素相同。
# 可用环境变量 GODOT 覆盖 Godot 控制台版的路径。
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT="${GODOT:-D:/work/Godot/Godot_v4.7.2-stable_win64_console.exe}"
ROOT="$(pwd -W 2>/dev/null || pwd)"
# 全片抽帧的原片秒数：每幕几张，换幕前后、叠化段都有
FILM_TIMES="5 12 18 22 25 27.4 30 33 40 45 56 62 75 86 92 98 108 120 132 146 156 168 178 190 198 202 206 215 225 236 239 243 248 255 262 272 280 293 298 303 306"
SHOT_FRAMES=60
FIXED_FPS=60

abs_path() {
	mkdir -p "$1"
	(cd "$1" && (pwd -W 2>/dev/null || pwd))
}

case "${1:-}" in
capture)
	[ $# -eq 2 ] || { echo "用法：tools/regress.sh capture <目录>" >&2; exit 2; }
	OUT="$(abs_path "$2")"
	mkdir -p "$OUT/film" "$OUT/shots"
	for t in $FILM_TIMES; do
		# 止点要比起点晚一帧（0.04 秒），正好存一张
		to="$(awk -v t="$t" 'BEGIN { printf "%.2f", t + 0.04 }')"
		"$GODOT" --fixed-fps "$FIXED_FPS" --path "$ROOT" res://lab/lab.tscn -- --full="$t" --full_to="$to" --full_seq="$OUT/film" 2>&1 \
			| grep -iE 'error|错误|失败' || true
	done
	for scene in lab/shots/*.tscn; do
		shot="$(basename "$scene" .tscn)"
		"$GODOT" --fixed-fps "$FIXED_FPS" --path "$ROOT" res://lab/lab.tscn -- --shot="$shot" --capture="$OUT/shots/$shot.png" --frames="$SHOT_FRAMES" 2>&1 \
			| grep -iE 'error|错误|失败' || true
	done
	echo "film: $(ls "$OUT/film" | wc -l) 张，shots: $(ls "$OUT/shots" | wc -l) 张 -> $OUT"
	;;
compare)
	[ $# -eq 3 ] || { echo "用法：tools/regress.sh compare <目录A> <目录B>" >&2; exit 2; }
	# 控制台码页不一定能显示中文，固定用 UTF-8 输出
	PYTHONIOENCODING=utf-8 python - "$2" "$3" <<'PY'
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SUFFIXES = (".png", ".jpg")


def load(path: Path) -> np.ndarray:
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.int16)


def images(root: Path) -> list[Path]:
    return sorted(p.relative_to(root) for p in root.rglob("*") if p.suffix in SUFFIXES)


# 固定帧步长以后，同一份代码截两次仍有少数几张差一点点（实测最多 0.2% 的像素差 1–4 级，平均差 0.002）。
# 来源没查清。平均差和最大差都在下面两个数以内的算"抖动内"，单独列出来但不算不同
JITTER_MEAN = 0.01
JITTER_MAX = 8

dir_a, dir_b = Path(sys.argv[1]), Path(sys.argv[2])
names = images(dir_a)
changed = 0
jitter = 0
missing = 0
for name in names:
    if not (dir_b / name).exists():
        print(f"{str(name):36s} B 里没有")
        missing += 1
        continue
    a, b = load(dir_a / name), load(dir_b / name)
    if a.shape != b.shape:
        print(f"{str(name):36s} 尺寸不同")
        changed += 1
        continue
    d = np.abs(a - b)
    if not d.any():
        continue
    # 平均差、最大差都是 0–255 级；不同的像素占全图的比例
    within_jitter = d.mean() <= JITTER_MEAN and d.max() <= JITTER_MAX
    label = "抖动内" if within_jitter else "不同  "
    print(f"{label} {str(name):32s} 平均差 {d.mean():.4f}  最大差 {int(d.max())}  不同的像素 {(d.max(axis=2) > 0).mean():.2%}")
    if within_jitter:
        jitter += 1
    else:
        changed += 1
extra = [p for p in images(dir_b) if not (dir_a / p).exists()]
for name in extra:
    print(f"{str(name):36s} A 里没有")
same = len(names) - changed - jitter - missing
print(f"共 {len(names)} 张：逐像素相同 {same} 张，抖动内 {jitter} 张，不同 {changed} 张，B 缺 {missing} 张，B 多 {len(extra)} 张")
sys.exit(1 if changed or missing else 0)
PY
	;;
*)
	echo "用法：tools/regress.sh capture <目录> | compare <目录A> <目录B>" >&2
	exit 2
	;;
esac
