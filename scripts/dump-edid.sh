#!/bin/bash
# 在 Ubuntu 下运行（建议 sudo bash dump-edid.sh）
# 用途：导出内置 eDP 屏的 EDID 到 Hackintosh/edid/，供 macOS 注入使用
set -e
BASE="$(cd "$(dirname "$0")/.." && pwd)"
OUTDIR="$BASE/edid"
mkdir -p "$OUTDIR"
OUT="$OUTDIR/edp-edid.bin"
found=0
for f in /sys/class/drm/card*-eDP-*/edid; do
  [ -s "$f" ] || continue
  cp "$f" "$OUT"
  echo "Found: $f -> $OUT"
  found=1
  break
done
if [ "$found" = 0 ]; then
  echo "ERROR: no non-empty eDP EDID found under /sys/class/drm"
  ls -l /sys/class/drm
  exit 1
fi
od -An -tx1 -v "$OUT" | tr -d ' \n' > "$OUTDIR/edp-edid.hex"
echo >> "$OUTDIR/edp-edid.hex"
base64 "$OUT" > "$OUTDIR/edp-edid.b64"
ls -l "$OUTDIR"/edp-edid.*
echo "--- hex ---"
cat "$OUTDIR/edp-edid.hex"
