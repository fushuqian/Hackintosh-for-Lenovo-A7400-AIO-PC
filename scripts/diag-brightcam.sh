#!/bin/bash
# 在 Ubuntu 维护系统下运行：sudo bash diag-brightcam.sh
# 用途：采集摄像头 USB / 亮度背光 / DSDT ACPI 信息到 Hackintosh/diagnostics/brightcam-diag/
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$BASE/diagnostics/brightcam-diag"
mkdir -p "$OUT/acpi"
sync

# 优先使用系统 iasl，否则使用解包在 Hackintosh/tools/acpica 里的 iasl
# RECOVERY 是 FAT32，文件没有可执行位，因此把 iasl 复制到 /tmp 并 chmod +x
IASL=""
if command -v iasl >/dev/null 2>&1; then
  IASL="$(command -v iasl)"
elif [ -f "$BASE/tools/acpica/usr/bin/iasl" ]; then
  mkdir -p /tmp/hackintosh-tools
  cp "$BASE/tools/acpica/usr/bin/iasl" /tmp/hackintosh-tools/iasl
  chmod +x /tmp/hackintosh-tools/iasl
  export LD_LIBRARY_PATH="$BASE/tools/acpica/usr/lib/x86_64-linux-gnu:${LD_LIBRARY_PATH:-}"
  IASL="/tmp/hackintosh-tools/iasl"
fi

echo "==> collecting ACPI tables"
if [ -d /sys/firmware/acpi/tables ]; then
  cp /sys/firmware/acpi/tables/DSDT "$OUT/acpi/" 2>/dev/null
  cp /sys/firmware/acpi/tables/SSDT* "$OUT/acpi/" 2>/dev/null
  for f in /sys/firmware/acpi/tables/dynamic/SSDT*; do
    [ -e "$f" ] && cp "$f" "$OUT/acpi/dyn_$(basename "$f")" 2>/dev/null
  done
  if [ -n "$IASL" ]; then
    for f in "$OUT"/acpi/*; do
      [ -f "$f" ] || continue
      case "$f" in *.dsl|*.txt) continue ;; esac
      "$IASL" -d -p "${f}.dsl" "$f" >/dev/null 2>&1 || true
    done
    echo "iasl: $IASL" > "$OUT/iasl-version.txt"
    "$IASL" -v >> "$OUT/iasl-version.txt" 2>&1
  else
    echo "iasl not installed; raw .aml saved. Extract downloads/acpica-tools_*.deb to Hackintosh/tools/acpica" > "$OUT/iasl-missing.txt"
  fi
fi

echo "==> collecting camera info"
{
  echo "===== lsusb ====="
  (command -v lsusb >/dev/null && lsusb) || echo "lsusb not installed"
  echo "===== lsusb -t ====="
  (command -v lsusb >/dev/null && lsusb -t) || true
  echo "===== /sys/bus/usb/devices ====="
  for d in /sys/bus/usb/devices/*; do
    [ -d "$d" ] || continue
    echo "-- $d"
    for p in product manufacturer idVendor idProduct bDeviceClass bInterfaceClass power/control driver; do
      [ -e "$d/$p" ] && printf "   %s=" "$p" && readlink -f "$d/$p" 2>/dev/null || true
      [ -f "$d/$p" ] && cat "$d/$p" 2>/dev/null
    done
  done
  echo "===== video4linux ====="
  ls -la /sys/class/video4linux 2>/dev/null
  ls -la /dev/video* 2>/dev/null
  echo "===== v4l2 ====="
  (command -v v4l2-ctl >/dev/null && v4l2-ctl --list-devices) || true
  echo "===== dmesg usb/camera ====="
  dmesg 2>/dev/null | grep -iE 'usb|cam|uvc|video|xhci|ihd|csi' | tail -300
  echo "===== dmidecode ====="
  (command -v dmidecode >/dev/null && dmidecode -s system-product-name -s system-manufacturer) || true
  echo "===== lspci ====="
  (command -v lspci >/dev/null && lspci -nnk) || true
} > "$OUT/camera.txt" 2>&1

echo "==> collecting brightness info"
{
  echo "===== /sys/class/backlight ====="
  for b in /sys/class/backlight/*; do
    [ -d "$b" ] || continue
    echo "-- $b"
    for p in type max_brightness brightness actual_brightness scale; do
      [ -f "$b/$p" ] && printf "%s: " "$p" && cat "$b/$p" 2>/dev/null
    done
  done
  echo "===== /sys/class/leds ====="
  ls -la /sys/class/leds 2>/dev/null
  echo "===== cmdline ====="
  cat /proc/cmdline 2>/dev/null
  echo "===== dmesg backlight/pwm ====="
  dmesg 2>/dev/null | grep -iE 'backlight|pwm|blc|pch|i915|drm.*(display|panel|brightness)|acpi.*video' | tail -300
  echo "===== xrandr ====="
  (command -v xrandr >/dev/null && xrandr --verbose) | grep -iE '^[A-Za-z]|backlight|brightness|connected|eDP|LVDS' | head -120
} > "$OUT/brightness.txt" 2>&1

echo "==> collecting input devices and ACPI events (5 sec)"
{
  echo "===== /proc/bus/input/devices ====="
  cat /proc/bus/input/devices 2>/dev/null
  echo "===== /sys/firmware/acpi/interrupts before ====="
  grep -H . /sys/firmware/acpi/interrupts/* 2>/dev/null
  if command -v acpi_listen >/dev/null 2>&1; then
    echo "===== acpi_listen (5 sec) ====="
    timeout 5 acpi_listen 2>&1 || true
  fi
} > "$OUT/input-acpi.txt" 2>&1

sync
echo "DONE -> $OUT"
ls -la "$OUT" "$OUT/acpi" 2>/dev/null
