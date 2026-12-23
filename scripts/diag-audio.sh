#!/bin/bash
# 在 Ubuntu 维护系统下运行：sudo bash diag-audio.sh
# 用途：采集 ALC235 codec 拓扑/引脚配置、ALSA 状态到 Hackintosh/diagnostics/audio-diag/
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$BASE/diagnostics/audio-diag"
mkdir -p "$OUT"

echo "==> collecting codec dumps"
for f in /proc/asound/card*/codec#*; do
  [ -f "$f" ] || continue
  n="$(echo "$f" | sed 's#^/proc/asound/##; s#/#_#g')"
  cp "$f" "$OUT/$n.txt" 2>/dev/null || cat "$f" > "$OUT/$n.txt" 2>/dev/null
done

echo "==> collecting ALSA / driver info"
{
  echo "===== /proc/asound/cards ====="
  cat /proc/asound/cards 2>/dev/null
  echo "===== aplay -l ====="
  (command -v aplay >/dev/null && aplay -l) || echo "aplay not installed"
  echo "===== arecord -l ====="
  (command -v arecord >/dev/null && arecord -l) || echo "arecord not installed"
  echo "===== amixer contents (first card) ====="
  (command -v amixer >/dev/null && amixer -c 0 contents) || echo "amixer not installed"
  echo "===== amixer scontrols ====="
  (command -v amixer >/dev/null && amixer -c 0 scontrols) || true
  echo "===== /sys/class/sound ====="
  ls -la /sys/class/sound 2>/dev/null
  echo "===== dmesg audio/hda ====="
  dmesg 2>/dev/null | grep -iE 'snd|hda|realtek|alc|audio|codec' | tail -300
  echo "===== lspci audio ====="
  (command -v lspci >/dev/null && lspci -nnk | grep -iA3 -E 'audio|multimedia') || true
  echo "===== /etc/modprobe.d ====="
  ls -la /etc/modprobe.d 2>/dev/null
  grep -R "snd-hda-intel\|model=" /etc/modprobe.d 2>/dev/null || true
} > "$OUT/alsa.txt" 2>&1

sync
echo "DONE -> $OUT"
ls -la "$OUT"
echo "Codec 引脚 Pin Default 摘要："
grep -h -E "Codec:|Address:|Pin Default|Pin-ctls|Pincap|Node 0x1[0-9a-f]" "$OUT"/*codec*.txt 2>/dev/null | head -100
