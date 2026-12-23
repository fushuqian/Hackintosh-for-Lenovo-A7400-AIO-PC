# Hackintosh for Lenovo 启天 A7400 AIO

Lenovo 启天 A7400 一体机安装 macOS Monterey 12.7.6 的 OpenCore 配置、排查记录与维护脚本。

> **重要：仓库中的 `config.plist` 与备份配置已清空 SMBIOS 敏感信息**（序列号 / MLB / SystemUUID / ROM 均为占位符，诊断日志中的序列号与硬件 UUID 也已脱敏）。
> 直接使用前必须自行生成一套新的 SMBIOS（见下方「使用前必做」），不要使用他人的序列号。

## 硬件

| 项目 | 规格 |
|---|---|
| 机型 | Lenovo 启天 A7400 一体机（主板 15133-1，H110，BIOS `M18KT19A`） |
| CPU | Intel Core i3-6100（Skylake） |
| 核显 | Intel HD Graphics 530（`8086:1912`） |
| 声卡 | Realtek ALC235（`10ec:0235`，子系统 `17aa:3118`，HDA `8086:a170`） |
| 无线 | Broadcom BCM4360 |
| 内存 / 硬盘 | 10 GB / 256 GB NVMe |
| 系统 | macOS Monterey 12.7.6（SMBIOS `iMac17,1`） |
| 引导 | OpenCore 1.0.8 + Lilu 1.7.2 + WhateverGreen 1.7.1 + AppleALC 1.9.8 + VirtualSMC 1.3.8 + NVMeFix 1.1.3 + RealtekRTL8111 3.0.0 |

## 当前状态

| 功能 | 状态 | 说明 |
|---|---|---|
| 内置屏幕 / 核显 | ✅ 已成功 | 需要合成 EDID 注入；1600x900，HD 530，VRAM 1536 MB，Metal 正常 |
| 亮度调节（系统设置滑块） | ✅ 已成功 | `SSDT-PNLF.aml` + `AppleBacklightDisplay` |
| 外接 HDMI | ✅ / 待回归 | Plan C 时 HDMI 单独输出正常；内屏成功后的同时双屏输出待确认 |
| 音频 | ✅ 可用（耳机孔） | 已固定 AppleALC layout 35（`alcid=35`）；耳机孔外接音箱播放正常；重启后音频设备需等待一段时间才出现。**机身内置扬声器硬件已被拆除，内置扬声器无声问题关闭，不再处理** |
| 内置麦克风 | ⛔ 不适用 | 机身内置扬声器/摄像头已被拆除；layout 35 的 ConfigData 禁用了 `0x12` 内置麦，macOS 下未实测 |
| 耳机孔 | ✅ 已确认 | 外接音箱可正常播放（layout 35，当前生效） |
| 侧面亮度按键 | ✅ 已实测正常 | `BrightnessKeys.kext` 1.0.3 生效，侧面 +/- 键可调物理亮度（已重启实测确认） |
| 摄像头 | ⛔ 关闭（硬件已拆除） | 拆机确认摄像头模块已被拆除，不再处理；此前 macOS 与 Ubuntu 均未枚举到设备属预期 |
| 睡眠唤醒 | ⏳ 未验证 | — |

### 显示要点

- `AAPL,ig-platform-id = 0x19160000`（`AAAWGQ==`），无 connector 补丁，不注入 `device-id`，SMBIOS `iMac17,1`
- `boot-args` 含 `agdpmod=pikera igfxonln=1`
- 本机内屏 `eDP` 不提供 EDID（`/sys/class/drm/card1-eDP-1/edid` 为 0 字节），因此通过 `DeviceProperties` 的 `AAPL00,override-no-connect` 注入 128 字节合成 EDID（`edid/edp-edid.bin`）
- 失败历史：Plan A/B 黑屏；Plan C 仅 HDMI；Plan D 注入合成 EDID 后内屏成功。详见 `HACKINTOSH-NOTES.md` 与 `docs/`。

### 音频要点

- 本机 codec：`0x10ec0235`（Linux 显示 ALC233/ALC235），Ubuntu 实测引脚：
  - `0x14 = 0x90170110` 内置扬声器（DAC `0x02` → mixer `0x0c` → `0x14`）
  - `0x21 = 0x02211020` 耳机输出
  - `0x12 = 0x90a60140` 内置麦克风
  - `0x19 = 0x02a11030` 外接麦克风
- 已测试 layout 3 / 21 / 33 / 35 时内置扬声器均无声（macOS 与 Ubuntu 下）；后来拆机确认**内置扬声器硬件已被拆除**，问题关闭
- 当前固定 **layout 35**（`alcid=35`，Lenovo Qitian M420）：耳机孔（`0x21`）外接音箱播放正常；已移除诊断参数 `alcverbs=1`，分析见 `docs/audio-layout-analysis.md`
- 当前 `boot-args`：`keepsyms=1 alcid=35 debug=0x100 agdpmod=pikera igfxonln=1`
- 当前 `Kernel->Add` 已加入 `BrightnessKeys.kext` 1.0.3（位于 AppleALC 之后）
- 已知现象：每次重启后系统需要一段时间才能识别音频设备

### 侧面亮度键要点

- Ubuntu 实测侧面亮度键通过 `LNXVIDEO` / `Video Bus` 发出 `KEY_BRIGHTNESSDOWN(224)`、`KEY_BRIGHTNESSUP(225)`，并触发 GPE16/GPE17
- DSDT：`\_GPE._E16` → `Notify(\_SB.PCI0.GFX0.DD1F, 0x87)`（减），`_E17` → `Notify(..., 0x86)`（加），即标准 ACPI Video 亮度通知
- 已添加 Acidanthera `BrightnessKeys.kext` 1.0.3，无需 DSDT 补丁；已实测侧面 +/- 键可正常调节物理亮度

### 摄像头要点（已关闭：硬件已拆除）

- 拆机确认本机摄像头模块已被拆除，无需继续排查；此前 macOS 与 Ubuntu 的 `lsusb` 均无摄像头设备属硬件缺失
- 历史定位记录：DSDT 中 `\_SB.PCI0.XHC.RHUB.HS08.CAM0` 的 `_STA=0x0F`、`_UPC` 可用，但没有 `_PS0/_PS3`/GPIO 电源方法可调用；ACPI 层无开关可改

## 仓库结构

```text
.
├── README.md
├── HACKINTOSH-NOTES.md          # 完整排查记录、当前状态、回退命令（维护前必读）
├── EFI/                         # 可直接使用的 OpenCore EFI（config 已脱敏）
│   ├── BOOT/BOOTx64.efi
│   └── OC/{ACPI,Drivers,Kexts,Resources,Tools,OpenCore.efi,config.plist}
├── configs/
│   ├── README.md
│   ├── current/config.plist     # 当前生效配置副本（已脱敏）
│   ├── golden/                  # 关键配置（Plan D 内屏、Plan J 最终音频、VESA 保底等，均已脱敏）
│   └── history/                 # 测试配置备份（Plan A/B、Plan H/I、layout 11/21/33/35/36 等，均已脱敏）
├── docs/
│   ├── 诊断报告.md              # 最初 kernel panic 与配置修复记录
│   ├── PLAN-D-README.md         # 合成 EDID 方案说明
│   ├── audio-layout-analysis.md # ALC235 layout 对比分析
│   ├── brightness-camera-findings.md # 亮度键与摄像头 ACPI 定位
│   └── README.txt / RECOVERY-README.txt # 早期目录说明
├── edid/                        # 合成 eDP EDID（.bin/.hex/.b64）
├── scripts/                     # Ubuntu / macOS 诊断脚本
├── diagnostics/                 # 诊断输出：音频 codec/ALSA、macOS 音频日志、亮度键探测、ACPI 表与反编译、GPU 诊断
├── backup/                      # EFI 历史全量备份（EFI/ 为早期备份，EFI-20261223-1523/ 为后续备份）
├── tools/                       # ocvalidate.linux、本地解包的 acpica/iasl
└── .gitignore
```

> 本仓库同时是 RECOVERY 分区 `Hackintosh/` 共享项目目录的同步副本；实际生效配置始终以 EFI 分区上的 `<EFI>/EFI/OC/config.plist` 为准。

## 使用前必做

1. **生成自己的 SMBIOS**（iMac17,1），替换 `EFI/OC/config.plist`（以及你选用的 `configs/` 下的配置）中：
   - `PlatformInfo → Generic → SystemSerialNumber`
   - `PlatformInfo → Generic → MLB`
   - `PlatformInfo → Generic → SystemUUID`
   - `PlatformInfo → Generic → ROM`（6 字节，建议用本机网卡 MAC 地址）
2. 校验配置：
   ```bash
   # Linux 可用 OpenCore 官方 ocvalidate（需与 OpenCore 1.0.8 匹配）
   ./ocvalidate config.plist
   # macOS 下
   ./Utilities/ocvalidate/ocvalidate /Volumes/EFI/EFI/OC/config.plist
   ```
3. 挂载 EFI 分区，将 `EFI/` 目录内容复制到 EFI 分区根目录的 `EFI/`（注意备份原 EFI）。

## 维护与诊断脚本

脚本统一从 RECOVERY 分区的 `Hackintosh/` 项目目录运行（与仓库同结构），路径自动按脚本所在位置计算。

### Ubuntu 维护系统

```bash
# 挂载分区
udisksctl mount -b /dev/nvme0n1p1   # EFI
udisksctl mount -b /dev/nvme0n1p2   # RECOVERY

ROOT=/run/media/fushuqian/RECOVERY/Hackintosh

# 采集 ALC235 codec / ALSA 状态
bash "$ROOT/scripts/diag-audio.sh"

# 采集摄像头 / 亮度 / ACPI 表（需要 root 读取 DSDT）
sudo bash "$ROOT/scripts/diag-brightcam.sh"

# 监听侧面按键事件（需 root，运行后按提示按侧面亮度键）
sudo bash "$ROOT/scripts/probe-keys.sh"

# 导出内屏 EDID（本机内屏 EDID 为 0 字节，通常仅作确认用）
bash "$ROOT/scripts/dump-edid.sh"
```

### macOS

```bash
# 采集当前音频 / AppleALC / AppleHDA 状态到 diagnostics/audio-diag/
bash /Volumes/RECOVERY/Hackintosh/scripts/macos-audio-diag.sh
```

## 配置回退

EFI 分区内的历史备份与 `configs/` 对应（名称可能不同）：

| 备份 | 用途 |
|---|---|
| `config-planD-edid.plist` | Plan D：内屏成功显示（`alcid=3`，带 `-v`） |
| `config-planC-pikera.plist` | Plan C：仅外接 HDMI 可用 |
| `config-vga.plist` | `-igfxvesa` 保底 |
| `config-planF-audio33.plist` | layout 33 音频候选（无 BrightnessKeys） |
| `config-planG-brightnesskeys.plist` | layout 33 + BrightnessKeys.kext |
| `config-planJ-final-audio35-brightnesskeys.plist` | 当前最终配置（layout 35 + BrightnessKeys，无 `alcverbs=1`） |

> 注意：EFI 分区上旧的 `config-planH-audio35-brightnesskeys.plist` 实际内容仍是 layout 33，`config-planI-debugverbs-audio35.plist` 实际不含 `alcverbs=1`；名称有误导，回退请以 `config-planJ-final-audio35-brightnesskeys.plist` 或 `HACKINTOSH-NOTES.md` 为准。

```bash
# Ubuntu 下回退到 Plan D（显示已验证成功）
cp "<EFI挂载点>/EFI/OC/config-planD-edid.plist" "<EFI挂载点>/EFI/OC/config.plist"
sync
```

更完整的失败记录、回退步骤和后续排查计划见 [`HACKINTOSH-NOTES.md`](HACKINTOSH-NOTES.md)。

## 上游项目

- [OpenCore](https://github.com/acidanthera/OpenCorePkg) 1.0.8
- [Lilu](https://github.com/acidanthera/Lilu) 1.7.2
- [WhateverGreen](https://github.com/acidanthera/WhateverGreen) 1.7.1
- [AppleALC](https://github.com/acidanthera/AppleALC) 1.9.8
- [VirtualSMC](https://github.com/acidanthera/VirtualSMC) 1.3.8
- [NVMeFix](https://github.com/acidanthera/NVMeFix) 1.1.3
- [RealtekRTL8111](https://github.com/Mieze/RTL8111_driver_for_OS_X) 3.0.0
- [BrightnessKeys](https://github.com/acidanthera/BrightnessKeys) 1.0.3

## 免责声明

本项目仅为个人在特定机型上的 Hackintosh 配置与排查记录，不保证适用于其他机器或系统版本。使用前请备份数据与 EFI；不要分享或使用他人的 SMBIOS 序列号。相关 kext 与 OpenCore 的版权/许可归各自上游项目所有。
