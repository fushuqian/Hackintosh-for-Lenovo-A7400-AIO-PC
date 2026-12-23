# 亮度按键与摄像头 ACPI 定位记录（2026-12-23）

原始数据位于 RECOVERY 分区：
`Hackintosh/diagnostics/brightcam-diag/`（`keys-probe-*.txt`、`acpi/`、`acpi-dsl/`、`camera.txt`、`brightness.txt`）。

## 1. 侧面亮度按键

### Ubuntu 实测事件

`probe-keys.sh` 在 20 秒监听期间，按机身侧面亮度键得到：

```text
1x Logitech K580  type=1 code=28 val=0   # 无关按键
60x Video Bus       type=1 code=224       # KEY_BRIGHTNESSDOWN
88x Video Bus       type=1 code=225       # KEY_BRIGHTNESSUP
gpe16: 38 -> 68   (30 次)
gpe17: 43 -> 87   (44 次)
gpe_all / sci 计数同步增加
```

- 输入设备名：`Video Bus`，`Phys=LNXVIDEO/video/input0`
- 即按键事件经过标准 **ACPI Video Extensions** 热键，不是厂商 WMI/EC 私有查询

### DSDT 对应方法

`acpi-dsl/DSDT.dsl`：

```asl
Scope (_GPE)
{
    Method (_E16, 0, NotSerialized)
    {
        Notify (\_SB.PCI0.GFX0.DD1F, 0x87)  // 亮度减
        Sleep (0xC8)
    }

    Method (_E17, 0, NotSerialized)
    {
        Notify (\_SB.PCI0.GFX0.DD1F, 0x86)  // 亮度加
        Sleep (0xC8)
    }
}
```

另有 `Scope (_GPE)` / `DD1F` 的 ACPI Video 设备（SSDT2 提供 `_BCL/_BCM/_BQC`），说明 BIOS 侧通知链路完整。

### 处理

- 添加 [Acidanthera BrightnessKeys.kext](https://github.com/acidanthera/BrightnessKeys) **1.0.3** 到 `EFI/OC/Kexts/`，在 `Kernel->Add` 中位于 `AppleALC.kext` 之后，`MinKernel=15.0.0`。
- BrightnessKeys 监听 ACPI 面板设备（`DD1F`）的 `0x86/0x87` 通知并转换为 HID 亮度键事件；本机 DSDT 已是标准通知，无需 `_Qxx`/`_E16` 补丁。
- 系统设置亮度滑块物理有效（`SSDT-PNLF` + `AppleBacklightDisplay`），因此按键转换后应直接走现有背光通路。
- **已重启实测正常**：侧面 +/- 键可正常调节物理亮度。

## 2. 摄像头

> **2026-12-24 更新：拆机确认本机摄像头模块硬件已被拆除（机器内没有摄像头），问题关闭，不再处理。** 以下为关闭前的排查记录。

### 现状

- Ubuntu `lsusb` 无任何摄像头设备，无 `/dev/video*`
- macOS `system_profiler SPCameraDataType` 为空，USB 总线上无摄像头
- 即操作系统未收到 USB 枚举，问题在 USB/ACPI/BIOS/硬件层，不是 macOS 驱动

### DSDT 结果

- `\_SB.PCI0.XHC.RHUB.HS08.CAM0`（`acpi-dsl/DSDT.dsl`）：
  - `_ADR = 0x08`，`_STA = 0x0F`，`_UPC = {0xFF, 0xFF, 0, 0}`
  - 无 `_PS0`、`_PS3`、GPIO 或电源方法可调用
  - 说明 ACPI 已声明 HS08 端口可用，且没有软件可控的摄像头电源开关
- DSDT 内还有 `I2C2.CAM0`（INT3471 IMX135）与 `I2C4.CAM1`（INT3474 OV2740），`_STA` 依赖 EC 字段 `SCSS == 1`；但本机 `lspci` 没有 Intel IPU/IPU3 设备，Ubuntu 也未见对应 `/dev/video` 或 IPU 驱动，无法确认是实际硬件。

### 结论

- **已关闭（2026-12-24）**：拆机确认硬件不存在，无需再查 BIOS/排线或写 SSDT。
