# Plan D 说明（内置 eDP 无 EDID → 注入合成 EDID）

更新时间：2026-12-23 22:10（Ubuntu 维护，已验证 EDID 并写入 Plan D）

## 关键结论

- Plan C（`config-planC-pikera.plist`）已确认：**外接 HDMI 正常**（HD 530 / 1536 MB / Metal），内置屏仍黑。
- macOS Plan A 日志明确显示：
  - FB0（内置 eDP）online，但 `DP-EDID set offset failed: 0xe00002f0`
  - 读取失败后 `newOnline=0` → `Disable display called for fb = 0`
- Ubuntu 下实测：
  - `/sys/class/drm/card1-eDP-1/edid` 为 **0 字节**
  - 原始 `dump-edid.sh` 直接失败：`ERROR: no non-empty eDP EDID found under /sys/class/drm`
  - 因此这块内屏**没有向系统提供 EDID**，无法 dump 出真实 EDID。
- Linux 当前靠 VBT/回退时序驱动内屏，xrandr 模式：1600x900@59.819Hz，118.000MHz，
  -HSync +VSync，H: 1600/1688/1856/2112，V: 900/903/908/934。

## 已生成的合成 EDID

- 文件：`RECOVERY/edp-edid.bin`（= `edp-edid-synthetic.bin`），以及 `.hex` / `.b64`
- 128 字节，EDID 1.3，Manufacturer `LEN`，Product Name `Lenovo A7400`
- 唯一 DTD：1600x900 @ 59.819 Hz（由上面 Linux 实际模式换算）
- 已用 `edid-decode` 校验通过，checksum `0x25`
- 不是从面板 dump 的真实 EDID，而是与 Linux 实际驱动时序匹配的合成 EDID。

## 已写入配置

- `EFI/OC/config-planD-edid.plist` = 当前 `EFI/OC/config.plist`
- 底稿：`config-planC-pikera.plist`
  - `AAPL,ig-platform-id = 0x19160000`
  - boot-args：`-v keepsyms=1 alcid=3 debug=0x100 agdpmod=pikera igfxonln=1`
- 新增 `DeviceProperties/Add/PciRoot(0x0)/Pci(0x2,0x0)/AAPL00,override-no-connect`
  = 128 字节合成 EDID
- `ocvalidate` 已通过
- **重启结果（2026-12-23 14:15）：成功**。内置屏 Lenovo A7400 1600x900 点亮，VRAM 1536 MB / Metal 正常；
  日志 `Using the override edid`、`newOnline=1, fOnline=1`。详见 `HACKINTOSH-NOTES.md`。

## 重启后判断

- 内屏亮 1600x900 且 HDMI 仍可用：成功。
- 内屏仍黑、HDMI 可用：回 Ubuntu 读取新日志（`DP-EDID` 是否仍失败，或是否变成背光/AGDC 问题）。
- 需要回退：
  - Plan C（仅 HDMI 可用）：`cp EFI/OC/config-planC-pikera.plist EFI/OC/config.plist`
  - VESA 保底：`cp EFI/OC/config-vga.plist EFI/OC/config.plist`
