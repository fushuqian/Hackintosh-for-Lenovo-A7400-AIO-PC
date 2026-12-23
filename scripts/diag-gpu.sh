#!/bin/bash
OUT=/Volumes/EFI/gpu-diag.txt
exec >"$OUT" 2>&1
echo "=== date ==="
date
echo "=== nvram boot-args ==="
nvram boot-args
echo "=== system_profiler SPDisplaysDataType ==="
system_profiler SPDisplaysDataType
echo "=== loaded graphics kexts ==="
kextstat 2>/dev/null | grep -Ei 'Lilu|WhateverGreen|AppleIntelSKL|AppleGraphics|IOFramebuffer' || true
echo "=== ioreg IGPU properties ==="
ioreg -l -w0 -p IODeviceTree | grep -i -E 'IGPU|AAPL,ig-platform-id|device-id|AppleDisplay' | head -120
echo "=== previous boot kernel graphics logs (last 2h) ==="
log show --last 2h --style compact --predicate 'process == "kernel" AND (eventMessage CONTAINS[c] "AppleIntelSKL" OR eventMessage CONTAINS[c] "framebuffer" OR eventMessage CONTAINS[c] "AppleGraphicsDevicePolicy" OR eventMessage CONTAINS[c] "AGDP" OR eventMessage CONTAINS[c] "IGPU" OR eventMessage CONTAINS[c] "display")' 2>/dev/null | tail -600
echo "=== previous WEG/Lilu logs (last 2h) ==="
log show --last 2h --style compact --predicate '(eventMessage CONTAINS[c] "WhateverGreen" OR eventMessage CONTAINS[c] "Lilu" OR eventMessage CONTAINS[c] "WEG")' 2>/dev/null | tail -600
echo "=== done ==="
date
