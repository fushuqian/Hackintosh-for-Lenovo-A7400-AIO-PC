#!/bin/bash
# 在 Ubuntu 下运行：sudo bash probe-keys.sh
# 用途：按提示按下机身侧面亮度键，记录 20 秒内 input 事件与 ACPI GPE 计数变化，
#       输出到 Hackintosh/diagnostics/brightcam-diag/keys-probe-*.txt
set -u
BASE="$(cd "$(dirname "$0")/.." && pwd)"
OUTDIR="$BASE/diagnostics/brightcam-diag"
mkdir -p "$OUTDIR"
OUT="$OUTDIR/keys-probe-$(date +%Y%m%d-%H%M%S).txt"

echo "请准备：脚本开始监听后有 20 秒时间，请多次按机身侧面的亮度 + / - 按钮（也按一次音量/其他热键作对照更好）。"
read -r -p "按回车开始..." _
echo "开始监听 20 秒，请按亮度键..."
python3 -u - "$OUT" <<'PY'
import sys, os, glob, time, struct, select

out_path = sys.argv[1]
out = open(out_path, 'w', encoding='utf-8')

def w(s=''):
    print(s)
    out.write(s + '\n'); out.flush()

def gpe_snapshot():
    snap = {}
    for p in glob.glob('/sys/firmware/acpi/interrupts/*'):
        try:
            with open(p) as f:
                txt = f.read().strip()
            snap[os.path.basename(p)] = txt
        except Exception:
            pass
    return snap

def input_names():
    names = {}
    try:
        data = open('/proc/bus/input/devices').read().strip().split('\n\n')
    except Exception:
        return names
    for blk in data:
        name = None; handlers = ''
        for line in blk.splitlines():
            if line.startswith('N: Name='): name = line.split('=',1)[1].strip('"')
            if line.startswith('H: Handlers='): handlers = line.split('=',1)[1]
        for h in handlers.split():
            if h.startswith('event'):
                names['/dev/input/' + h] = name or h
    return names

names = input_names()
w('===== input devices =====')
for k,v in sorted(names.items()):
    w(f'{k}: {v}')

fds = {}
for p in sorted(glob.glob('/dev/input/event*')):
    try:
        fds[os.open(p, os.O_RDONLY|os.O_NONBLOCK)] = p
    except Exception as e:
        w(f'cannot open {p}: {e}')

before = gpe_snapshot()
w('\n===== key/switch events (20s) =====')
start = time.time()
counts = {}
try:
    while time.time() - start < 20:
        r, _, _ = select.select(list(fds.keys()), [], [], 0.5)
        for fd in r:
            p = fds[fd]
            try:
                buf = os.read(fd, 24*128)
            except BlockingIOError:
                continue
            for i in range(0, len(buf) - 23, 24):
                sec, usec, typ, code, val = struct.unpack('@llHHi', buf[i:i+24])
                if typ in (1, 5):  # EV_KEY, EV_SW
                    # ignore noisy keyboard/mouse repeats? keep all for diagnosis
                    name = names.get(p, p)
                    w(f'{time.time()-start:6.2f}s {name:42s} type={typ} code={code} val={val}')
                    counts[(name, typ, code)] = counts.get((name, typ, code), 0) + 1
finally:
    for fd in fds:
        try: os.close(fd)
        except Exception: pass

w('\n===== event summary =====')
for k, v in sorted(counts.items()):
    w(f'{v:4d}x {k}')

after = gpe_snapshot()
w('\n===== changed ACPI GPE/interrupt counters =====')
def parse_first(s):
    part = s.split()[0] if s.split() else ''
    try: return int(part)
    except Exception: return None
changed = 0
for k in sorted(set(before)|set(after)):
    b = before.get(k, ''); a = after.get(k, '')
    if b != a:
        bv, av = parse_first(b), parse_first(a)
        if bv is not None and av is not None and bv == av and b == a:
            continue
        w(f'{k}: {b!r} -> {a!r}')
        changed += 1
if not changed:
    w('(no changes)')
w(f'\nSaved: {out_path}')
out.close()
PY
sync
echo "DONE -> $OUT"
