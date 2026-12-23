# Hackintosh Notes — Lenovo 启天 A7400 AIO

最后更新：2026-12-24（内屏 Plan D 成功；侧面亮度键重启实测正常；已实际应用 Plan J：layout 35 + BrightnessKeys、移除 `alcverbs=1`；拆机确认内置扬声器与摄像头模块硬件已拆除，相关无声/未枚举问题关闭；耳机孔外接音箱正常。剩余仅 HDMI 同时输出回归与收尾清理）

> **给下次处理的 Agent / 人：开始操作前，必须先完整读取本文件，并读取实际 `<EFI分区>/EFI/OC/config.plist`。**
> 不要只凭工作目录里的旧 `EFI-fixed`、旧对话或历史报告判断当前配置。
> **已拆机确认：本机内置扬声器与摄像头硬件不存在，不要把它们当软件/配置问题继续排查。**

用途：如果重启后黑屏，启动 Ubuntu/Linux 维护系统，让 Agent 先读本文件，再继续排查/修改。

## 当前状态（最重要，2026-12-24）

- **显示 / 核显：已成功（Plan D）**
  - 内核日志：`[EDID] Using the override edid`、`return 0`；`newOnline=1, fOnline=1, newPortType=3`；`Connection_probe: newOnline=1, fOnline=1`
  - `system_profiler`：Lenovo A7400 1600x900 Internal，Main Display，Online；HD 530，VRAM 1536 MB，Metal 支持
  - ioreg：`AppleBacklightDisplay` 在线，`IODisplayEDID` 为注入的合成 EDID
  - 关键配置：`AAPL,ig-platform-id = 0x19160000`（`AAAWGQ==`）、无 connector 补丁、SMBIOS `iMac17,1`、不注入 `device-id`、`agdpmod=pikera igfxonln=1`
  - 合成 EDID：`AAPL00,override-no-connect` = 128 字节（源文件 `Hackintosh/edid/edp-edid.bin`）
- **当前配置状态（2026-12-23 17:10 已应用 Plan J 到实际 EFI）**
  - `<EFI>/EFI/OC/config.plist` 已通过管理员授权挂载并实际更新；`boot-args = keepsyms=1 alcid=35 debug=0x100 agdpmod=pikera igfxonln=1`，`layout-id = 23000000` (35)，`BrightnessKeys.kext` 与 `AppleALC.kext` 保持启用。
  - 相对修改前的唯一变化：从 boot-args 移除诊断参数 `alcverbs=1`。`plutil -lint` 通过，plistlib 读取正常。
  - 修改前实际备份：`<EFI>/EFI/OC/config-backup-before-planJ-20261223-1720.plist`；项目副本：`configs/history/config-planI-debugverbs-audio35-actual.plist`。
  - 正式配置备份：`<EFI>/EFI/OC/config-planJ-final-audio35-brightnesskeys.plist`；项目快照：`configs/current/config.plist` = `configs/golden/planJ-final-audio35-brightnesskeys.plist`。
  - 注意：EFI 上旧的 `config-planH-audio35-brightnesskeys.plist` 实际内容仍是 layout 33，名称与内容不符，不要拿它回退 layout 35；EFI 上旧的 `config-planI-debugverbs-audio35.plist` 实际不含 `alcverbs=1`，名称同样有误导。以 Plan J 为准。
  - 显示/亮度配置保持已验证状态；不要为音频排查改动显示注入或移除 BrightnessKeys。
- **侧面物理亮度按键：已重启实测正常**（`BrightnessKeys.kext` 1.0.3 生效，+/- 键可调物理亮度）。
- **拆机确认：本机内置扬声器和摄像头模块硬件已被拆除**（机器里没有这两个部件）。
  - 内置扬声器无声、摄像头未枚举均为硬件缺失所致，**相关问题关闭，不再排查/修改配置**。
  - 耳机孔外接音箱输出正常（layout 35），现有配置保持不变。
- **音频状态（2026-12-24 更新）**：硬件无内置扬声器；layout 35 下 macOS 耳机孔外接音箱可正常播放；每次重启后音频设备延迟出现仍属可观察现象（影响耳机孔使用时可单独记录时长）。日常布局保持 layout 35、无 `alcverbs=1`。历史诊断记录见 `diagnostics/audio-diag/macos-audio-followup-20261223.md`。
- **显示回退主线**
  - Plan D 配置：`<EFI>/EFI/OC/config-planD-edid.plist`（`alcid=3`、带 `-v`、Target 67）也已实测内屏成功
  - 副本：`Hackintosh/configs/golden/planD-edid.plist`
  - 回退命令：
    ```bash
    cp "<EFI挂载点>/EFI/OC/config-planD-edid.plist" "<EFI挂载点>/EFI/OC/config.plist"
    sync
    ```
  - Plan C（仅 HDMI 可用）：`config-planC-pikera.plist` → `golden/planC-hdmi.plist`
  - VESA 保底：`config-vga.plist` → `golden/vesa.plist`（不要直接去掉 `-igfxvesa` 测试，含旧错误补丁）
- **项目目录已迁移**：见下节「分区与文件位置」

## 已确认失败 / 历史（不要重复）

- **显示**
  - Plan A：`0x19160000` + `agdpmod=vit9696 igfxonln=1 igfxagdc=0`，内置/HDMI 全黑
  - Plan B：`0x19120000` + 同 boot-args，内置/HDMI 仍全黑
  - Plan C：Plan A/B 的显示问题解决后外接 HDMI 正常（HD 530 / 1536 MB / Metal），内置屏仍黑
  - 内屏本身 `/sys/class/drm/card1-eDP-1/edid` 为 **0 字节**；Plan A 日志 `DP-EDID set offset failed` + `newOnline=0`；Plan D 注入合成 EDID 后成功
  - 合成 EDID 参数：1600x900 @ 59.819 Hz，118.000 MHz，H 1600/1688/1856/2112，V 900/903/908/934，-HSync +VSync；128 字节 EDID 1.3，Manufacturer LEN，Product Name `Lenovo A7400`
  - `dump-edid.sh` 因内屏 EDID 为空而失败属预期
- **音频（2026-12-23 15:25 汇总）**
  - 声卡：Realtek ALC235（Linux 显示 ALC233 名，Vendor `0x10ec0235`，Subsystem `0x17aa3118`，PCI `8086:a170`，HDA 驱动 `snd_hda_intel`）；AppleALC 1.9.8 + Lilu 1.7.2
  - layout 3（Mirone Laptop Patch ALC235）：AppleHDAEngineOutput 建立、设备可见、`afplay` 无报错，但物理扬声器无声
  - layout 21（Lenovo C530 Desktop，Andres ZeroCross）：能识别 Internal Speakers，但物理扬声器无声
  - layout 35（Lenovo Qitian M420）：早先曾报告系统里没有音频设备；**2026-12-23 16:30 后续测试已能枚举 Built-in Output / Internal Speakers，但仍无声**，见最新跟进记录
  - layout 33（Lenovo A340-22IWL AIO）：**当前切到 layout 33 待验证**；分析见 `Hackintosh/diagnostics/audio-diag/layout-analysis.md`
    - AppleALC 1.9.8 中 layout 33 的 `ConfigData` 不覆盖 `0x14`（保留硬件默认 `0x90170110`，正好是内置扬声器），`0x21` 精确匹配 `0x02211020`，`0x12`/`0x19` 仅 association 编号差异
    - layout 21 的 ConfigData 把 `0x1b` 当内置扬声器并禁用 `0x14` → 解释了为何识别 Internal Speakers 却无声
    - layout 35 虽 `0x14` 匹配，但禁用了 `0x12` 内置麦并把 `0x1a` 当 mic；早期测试曾报告无音频设备，后续已能枚举输出但内置扬声器仍无声，详见最新跟进记录
  - layout 11 / 36：配置已备但未见实测记录
  - **Ubuntu 下 ALC235 codec 拓扑（2026-12-23 15:24 采集，`Hackintosh/diagnostics/audio-diag/`）**
    - `0x12` Pin Default `0x90a60140` 内置麦克风（Fixed Mic at Int）
    - `0x14` Pin Default `0x90170110` 内置扬声器（Fixed Speaker at Int）；经 mixer `0x0c`（输入 `0x02` DAC + `0x0b`）；Pin-ctls `0x40: OUT`，EAPD 已开
    - `0x19` Pin Default `0x02a11030` 外接麦克风（Jack Mic Ext Front）
    - `0x21` Pin Default `0x02211020` 耳机输出（Jack HP Out Ext Front）；经 mixer `0x0d`（输入 `0x03` DAC + `0x0b`）；Pin-ctls `0xc0: OUT HP`
    - 未用/禁用：`0x17` `0x40000000`，`0x18/0x1a/0x1b/0x1e` `0x411111f0`，`0x1d` 内部/未知
    - DAC `0x02`/`0x03` 均 Stereo Amp-Out，amp 初始值 `0x38`/`0x00`
    - HDMI 音频为独立 codec `80862809`（card0 codec#2）
    - 内置麦克风在 Ubuntu 下 ALSA Capture/Internal Mic Boost 控件正常；**用户当前没有有线耳机，无法实测耳机孔输出**
  - 以下是该时点的历史计划，已被 2026-12-23 16:50 的后续诊断更新取代：
    1. 确认内屏正常；在声音设置查看输出/输入设备，播放测试音验内置扬声器，测试内置麦克风录音
    2. 运行 `bash /Volumes/RECOVERY/Hackintosh/scripts/macos-audio-diag.sh` 抓日志
    3. 若 layout 33 仍无声，用 AppleALC Release 自带 `alc-verb` 对 layout 33/21 调试 `0x14` 路径的 amp/EAPD/GPIO verb；若只差 verb 用 `DeviceProperties` 的 `alc-verbs` 固化
    4. 若仍无解，再换 layout 36 或走自定义 AppleALC layout（需 macOS/Xcode 构建）
  - Ubuntu 下可补做：`speaker-test -D plughw:0,0 -c 2 -t sine -l 1` 与 `arecord` 内置麦录音，并把播放中 codec dump 存回 `audio-diag/`
- **亮度**
  - `SSDT-PNLF.aml` 已加载（Skylake，`_UID=16` / PWMMax 0x56c），`AppleBacklightDisplay`、`AppleIntelPanelA` 在线
  - 系统设置亮度滑块**物理有效**（用户 14:40 确认）→ 背光通路正常
  - 侧面物理亮度按钮无反应；`AGDCBacklightControl: Didn't find DPMicro`、`PWM_STATUS=0`、ioreg `bklt` 保持 622 属已知现象，不是滑块失效原因
  - **2026-12-23 15:44 Ubuntu 实测（`diagnostics/brightcam-diag/keys-probe-*.txt`、`acpi-dsl/DSDT.dsl`）**：
    - 按侧面亮度键时 `Video Bus`（`LNXVIDEO` / `\_SB.PCI0.GFX0`）产生标准输入事件：`KEY_BRIGHTNESSDOWN=224`（60 次）、`KEY_BRIGHTNESSUP=225`（88 次）
    - 同时 `gpe16`、`gpe17` 计数变化；DSDT `Scope(_GPE)` 中：`_E16` → `Notify(\_SB.PCI0.GFX0.DD1F, 0x87)`（亮度减），`_E17` → `Notify(\_SB.PCI0.GFX0.DD1F, 0x86)`（亮度加）
    - 结论：固件/EC 热键链路完全正常，走标准 ACPI Video 亮度通知；macOS 缺的是把 `0x86/0x87` 通知转换成亮度键事件
  - **修复（已重启验证正常）**：已添加 `BrightnessKeys.kext` 1.0.3（Acidanthera，Lilu 插件，监听 ACPI 面板通知 0x86/0x87 并分发亮度键事件）；无需 DSDT 补丁（DSDT 已是标准 `DD1F` 通知，符合其自动探测）；重启后侧面 +/- 键实测可调物理亮度。
- **摄像头（2026-12-24 关闭：硬件已拆除）**
  - macOS 完全没有摄像头；ACPI 中位于 `XHC@140000 / RHUB / HS08 / CAM0@8`，HS08 下无 `IOUSBHostDevice`
  - **Ubuntu 下 `lsusb` 也无摄像头、无 `/dev/video*`**（2026-12-23 15:20 检查）→ 不是 macOS 驱动缺失
  - **2026-12-23 15:44 DSDT 分析**（`diagnostics/brightcam-diag/acpi-dsl/DSDT.dsl`）：
    - `\_SB.PCI0.XHC.RHUB.HS08.CAM0`：`_ADR=0x08`，`Name(_STA,0x0F)`，`_UPC` 全 FF（可连接），**没有 `_PS0/_PS3` 或 GPIO/电源方法可调用**；因此不是 ACPI 没上电，而是 HS08 端口上根本没有 USB 设备响应
    - DSDT 里另有 `I2C2.CAM0`（INT3471 IMX135）和 `I2C4.CAM1`（INT3474 OV2740）设备，其 `_STA` 依赖 EC 字段 `SCSS==1`；但本机 `lspci` 没有 Intel IPU（IPU3）PCI 设备，Ubuntu 也无 IPU3 驱动/`/dev/video`，且 I2C 总线上只有 2-0036/0037/0050 等设备，不能确认摄像头为 I2C 类型
    - 结论：软件/ACPI 层没有可改的开关；**2026-12-24 拆机确认摄像头模块硬件已被拆除，问题关闭**，不再查 BIOS/排线
- **其他待回归**
  - HDMI 与内屏同时输出：Plan D 的日志里只看到内屏在线（`FB1` HPD low / AUX timeout / `Port Enable for fb1 with state=0`）；需确认 HDMI 线插上时是否输出
  - 音频设备重启后延迟枚举：如需继续，单独记录时长与是否自行恢复
  - 以上确认后，最后再清理 `debug=0x100`、`keepsyms=1`、`Debug->Target`、`ApplePanic` 等调试项

## 分区与文件位置（2026-12-23 15:25 更新）

- `nvme0n1p1`：300 MB EFI（OpenCore 引导）
  - Ubuntu 挂载：`udisksctl mount -b /dev/nvme0n1p1` → `/run/media/fushuqian/EFI/`
  - macOS 挂载：`diskutil mount disk0s1` → `/Volumes/EFI/`
  - 实际配置：`<EFI>/EFI/OC/config.plist`
  - 历史备份：`<EFI>/EFI/OC/config-*.plist`
  - EFI 根目录 `opencore-*.txt`：OpenCore 日志，不含 macOS 内核/GPU 接管后的日志
- `nvme0n1p2`：2 GB RECOVERY（FAT32，卷标 `RECOVERY`）
  - `com.apple.recovery.boot/` **保留在根目录，不要移动/删除**
  - `HACKINTOSH-README.txt`：根目录入口指引
  - `Hackintosh/`：项目总目录
    - `README.md`：目录说明与常用命令
    - `HACKINTOSH-NOTES.md`：本文件
    - `docs/`：`诊断报告.md`、`PLAN-D-README.md`、`README.txt`
    - `configs/current/config.plist`：当前配置副本
    - `configs/golden/`：`planD-edid.plist`、`planC-hdmi.plist`、`vesa.plist`、`planF-audio33.plist`、`planG-brightnesskeys.plist`、`current-20261223-1523.plist`
    - `configs/history/`：其余历史配置
    - `scripts/`：`diag-audio.sh`、`diag-brightcam.sh`、`probe-keys.sh`、`macos-audio-diag.sh`、`dump-edid.sh`、`diag-gpu.sh`
    - `diagnostics/`：`audio-diag/`（含 `layout-analysis.md`）、`brightcam-diag/`（含原始 ACPI 表、`acpi-dsl/` 反汇编、`keys-probe-*.txt`）、`gpu-diag.txt`
    - `edid/`：`edp-edid.bin`、`edp-edid-synthetic.bin`、`edp-edid.hex`、`edp-edid.b64`
    - `ssdt-src/`：后续 SSDT 源文件
    - `backup/`：`EFI/`（早期备份）、`EFI-20261223-1523/`（当前 EFI 全量备份）
    - `tools/`：`ocvalidate.linux`、`acpica/`（本地解包的 iasl）
- `nvme0n1p3`：macOS APFS（已安装，macOS Monterey 12.7.6）
- 工作目录同步副本：`~/桌面/Hackintosh/EFI-fixed/OC/config.plist`（**已滞后，以实际 EFI 为准**）

## 常用命令

```bash
# Ubuntu 挂载
udisksctl mount -b /dev/nvme0n1p1
udisksctl mount -b /dev/nvme0n1p2
ROOT=/run/media/fushuqian/RECOVERY/Hackintosh
EFI=/run/media/fushuqian/EFI/EFI/OC

# 校验配置
"$ROOT/tools/ocvalidate.linux" "$EFI/config.plist"

# 诊断（brightcam 需要 root）
bash "$ROOT/scripts/diag-audio.sh"
sudo bash "$ROOT/scripts/diag-brightcam.sh"

# 修改 plist 前先备份
cp "$EFI/config.plist" "$EFI/config-planF-目标.plist"
# 修改后验证
python3 -c "import plistlib; plistlib.load(open('$EFI/config.plist','rb'))"
"$ROOT/tools/ocvalidate.linux" "$EFI/config.plist"
sync
```

## 机器信息

- 机型：Lenovo 启天 A7400 一体机（主板 15133-1，H110，BIOS `M18KT19A` 2017-12-18）
- CPU：Intel Core i3-6100（Skylake）
- 核显：Intel HD Graphics 530，设备 ID `0x1912`（macOS 原生支持，不注入 `device-id`）
- 声卡：Realtek ALC235（`10ec:0235`，子系统 `17aa:3118`）
- 无线：Broadcom BCM4360（子系统 `106b:0117`）
- 系统：macOS Monterey 12.7.6，SMBIOS `iMac17,1`
- 引导：OpenCore 1.0.8 + Lilu 1.7.2 + VirtualSMC 1.3.8 + WhateverGreen 1.7.1 + AppleALC 1.9.8 + NVMeFix 1.1.3 + RealtekRTL8111 3.0.0
- 内存 10 GB / NVMe 256 GB（金泰克，RTS5765DL）

## framebuffer / boot-args 取值参考

| 平台 ID | bytes（十六进制） | Base64 | 说明 |
| --- | --- | --- | --- |
| 0x19160000 | 00 00 16 19 | `AAAWGQ==` | 移动版，con0 LVDS + DP/DP（Plan D 当前使用） |
| 0x19120000 | 00 00 12 19 | `AAASGQ==` | 桌面默认，DP/DP（Plan B 失败） |
| 0x191B0000 | 00 00 1B 19 | `AAAbGQ==` | 另一组移动版连接器，候选 |
| 0x191E0000 | 00 00 1E 19 | `AAAeGQ==` | 移动版连接器，候选 |
| 0x19260000 | 00 00 26 19 | `AAAmGQ==` | 移动版连接器，候选 |

- `AAPL00,override-no-connect` 用于显示器 0（内置 eDP）EDID 注入。

## 注意与恢复

- 不要在 Linux 维护时删除 `EFI/OC/Kexts`、`EFI/OC/Drivers`、`EFI/OC/ACPI`、`EFI/BOOT` 下文件。
- RECOVERY 分区是 FAT32：不要用符号链接；脚本用 `bash 路径` 运行。
- 改配置前保留新的 `config-planX-*.plist` 备份；出现黑屏先按「显示回退主线」回退 Plan D 再用 HDMI 或 Ubuntu 排查。
- 音频测试只用耳机孔外接音箱（本机已无内置扬声器硬件）；用户目前没有有线耳机，耳机本体待以后有设备再验证。
