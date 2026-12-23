# ALC235 音频 layout 分析（2026-12-23 15:30）

## 硬件（Ubuntu 实测）

- Codec：`Realtek ALC233/ALC235`，Vendor `0x10ec0235`，Subsystem `0x17aa:3118`，PCI `8086:a170`
- Pin Default：

| Node | 配置值 | 用途 |
|---|---|---|
| `0x12` | `0x90a60140` | 内置麦克风 |
| `0x14` | `0x90170110` | 内置扬声器（DAC `0x02` → mixer `0x0c` → `0x14`） |
| `0x19` | `0x02a11030` | 外接麦克风 |
| `0x21` | `0x02211020` | 耳机输出（DAC `0x03` → mixer `0x0d` → `0x21`） |
| `0x17/18/1a/1b/1d/1e` | 未使用/禁用 | — |

## AppleALC 1.9.8 内置 ALC235 (0x10ec0235) layout 对比

从 `AppleALC.kext/Contents/Info.plist` 的 `HDAConfigDefault` 解析 `ConfigData` 得到实际 pin config：

| Layout | 说明 | `0x12` 内置麦 | `0x14` 内置扬声器 | `0x21` 耳机 | 结论 |
|---|---|---|---|---|---|
| 3 | Mirone Laptop Patch | `90a60010` | `90170020` | `012b1060` | 失败：能建输出但无声；pin 与硬件不符 |
| 21 | Lenovo C530 Desktop | 禁用 | **禁用**（把 `0x1b` 当扬声器） | `022b1040` | 失败：硬件扬声器在 `0x14`，被禁用，故无声 |
| 35 | Lenovo Qitian M420 | 禁用 | `90170110`（与硬件一致） | `02211050` | 用户报告系统无音频设备；且内置麦被禁用 |
| **33** | **Lenovo A340-22IWL AIO** | `90a60130`（接近） | **不覆盖，保留硬件默认 `90170110`** | **`02211020`（完全一致）** | **当前最佳候选，尚未实测** |
| 36 | Lenovo Tianyi 510 Pro | 禁用 | `90170140`（接近） | `02211050` | 次选 |
| 72 | Lenovo M920x | 禁用 | `90170110` | `02211050` | 次选 |

Layout 33 的 ConfigData：

```
01271c30 01271d01 01271ea6 01271f90   # 0x12 内置麦 90a60130
01971c40 01971d10 01971ea1 01971f02   # 0x19 外接麦 02a11040
01b71c10 01b71d01 01b71e17 01b71f90   # 0x1b 另一路扬声器 90170110
01b70c02                              # 0x1b EAPD
02171c20 02171d10 02171e21 02171f02   # 0x21 耳机 02211020（精确）
02170c02                              # 0x21 EAPD
```

`0x14` 没有覆盖 verb，保留固件默认 `0x90170110`，与本机硬件完全一致；`0x21` 也与本机完全一致；内置麦/外接麦只是 association 编号差异（`30/40` vs `40/30`），不影响节点类型。因此选择 **layout 33** 作为下一测试配置。

## 已做的配置变更

- 新增备份并生效：`<EFI>/EFI/OC/config-planF-audio33.plist`（自当前 15:23 配置复制，仅改 `alcid=33` 与 `layout-id=33`）
- 当前生效 `config.plist` = `config-planF-audio33.plist`，已 `ocvalidate` 通过
- 镜像：`Hackintosh/configs/current/config.plist`、`configs/golden/planF-audio33.plist`
- 回退：`config-planD-edid.plist`（内屏成功显示配置）

## 下次 macOS 启动后

1. 先确认内屏显示仍正常（本次只改音频 boot-arg / layout-id）。
2. 查看“系统偏好设置 → 声音”是否有输出/输入设备；播放测试音听内置扬声器；用语音备忘录/QuickTime 测试内置麦克风。
3. 运行 `bash /Volumes/RECOVERY/Hackintosh/scripts/macos-audio-diag.sh` 保存日志到 `Hackintosh/diagnostics/audio-diag/macos-audio-*.txt`。
4. 若仍无声：用 AppleALC Release 的 `alc-verb` 对比/调试；若只差 verb 则加 `alc-verbs`。

## 备注

- 用户当前没有有线耳机，耳机孔输出无法实测；只能依据 Linux pin 配置判断路由。
- Ubuntu 下 `speaker-test` / 内置麦克风录音结果仍待补充到本目录。
