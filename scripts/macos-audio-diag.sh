#!/bin/bash
# 在 macOS 下运行：bash /Volumes/RECOVERY/Hackintosh/scripts/macos-audio-diag.sh
# 用途：采集 macOS 当前音频/AppleALC/AppleHDA 状态到 Hackintosh/diagnostics/audio-diag/
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
OUTDIR="$BASE/diagnostics/audio-diag"
mkdir -p "$OUTDIR"
TS="$(date +%Y%m%d-%H%M%S)"
OUT="$OUTDIR/macos-audio-$TS.txt"

{
  echo "===== date ====="
  date
  echo "===== uname ====="
  uname -a
  echo "===== nvram boot-args ====="
  nvram boot-args 2>&1
  echo "===== system_profiler SPAudioDataType ====="
  system_profiler SPAudioDataType 2>&1
  echo "===== system_profiler SPDisplaysDataType (brief) ====="
  system_profiler SPDisplaysDataType 2>&1 | head -60
  echo "===== loaded AppleALC/Lilu/AppleHDA kexts ====="
  kmutil showloaded 2>&1 | grep -iE 'AppleALC|Lilu|AppleHDA|VirtualSMC' || true
  echo "===== ioreg HDA / codec / layout ====="
  ioreg -l -w0 2>/dev/null | grep -iE 'AppleHDA|IOHDACodec|layout-id|alc-layout-id|ALC235|Realtek|Internal Speakers|Internal Microphone|Headphone' | head -200
  echo "===== ioreg HDEF ====="
  ioreg -l -w0 -p IOService 2>/dev/null | grep -i -A25 -E 'HDEF@1F,3|AppleHDAController' | head -240
  echo "===== kernel log (last 10m audio/hda) ====="
  log show --last 10m --style compact --predicate 'process == "kernel" OR process == "kernelmanagerd"' 2>/dev/null | grep -iE 'AppleHDA|AppleALC|ALC|HDA|audio|codec|layout' | tail -300
  echo "===== afplay quick test (3s built-in test sound) ====="
  if [ -f /System/Library/Sounds/Ping.aiff ]; then
    ( afplay -t 1 /System/Library/Sounds/Ping.aiff 2>&1; echo "afplay exit=$?" ) || true
  fi
} > "$OUT" 2>&1

echo "Saved: $OUT"
echo "--- key lines ---"
grep -n -iE 'Internal Speakers|Internal Microphone|Headphone|layout-id|AppleALC|AppleHDA|afplay exit|Default Output Device' "$OUT" | head -80
