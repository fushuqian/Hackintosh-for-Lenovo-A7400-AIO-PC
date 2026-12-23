# macOS ALC235 扬声器后续诊断

日期：2026-12-23，约 16:30–16:45（本机时间）

> **2026-12-24 更新：拆机确认本机内置扬声器与摄像头模块硬件已被拆除（机器内没有喇叭），内置扬声器无声属硬件缺失。相关问题关闭，不再继续排查或修改音频配置。** 保留耳机孔外接音箱可用的日常配置（layout 35）。以下为关闭前的诊断记录。

## 当前结论

macOS 能枚举并选择 `Built-in Output / Internal Speakers`，播放进程和 AppleHDA 输出引擎也有活动；ALC235 的 DAC/扬声器 pin 路径读数看起来已启用并解除静音，但用户在多轮确认听内置扬声器时均未听到测试音。切换几种 codec GPIO 输出状态也没有改善。

用户后来确认：**Ubuntu 下内置音箱也没有声音；macOS 下耳机孔接外置音箱有声音；每次重启后，系统一开始还会有一段时间识别不到音频设备。**内置扬声器跨 macOS 与 Ubuntu 都无声，而 macOS 耳机孔能出声，问题更集中在内置扬声器专属路径（扬声器功放供电/使能、GPIO、线路/喇叭），但仍需用播放时 Linux 状态和硬件检查区分，不能仅凭现象定论。

**下一步不再把换 AppleALC layout 当作主线**：优先检查 Linux 播放时 Speaker 控件/codec path/GPIO 状态，再检查 BIOS 音频设置及内置功放/喇叭连接；另行记录 macOS 重启后音频设备何时出现、是否自行出现。不要继续盲试 codec verb，也不要改 EFI 音频配置。

### 音频布局决策（用户最新确认）

- 用户正在播放视频，听到的正常声音明确来自**macOS 耳机孔外接音箱**，不是内置扬声器。故这只确认当前 layout 下耳机孔输出可用，不能视为内置扬声器已恢复。
- 建议日常保留 `layout-id=35`（当前已知耳机孔输出可工作的 layout），并移除诊断用途的 `alcverbs=1`；保留 `BrightnessKeys.kext` 及显示相关设置。项目中已有无 `alcverbs=1` 的 `configs/golden/planH-audio35-brightnesskeys.plist` 对照配置。
- 2026-12-23 17:10 已实际应用：挂载 `disk0s1` 后备份并写入 `<EFI>/EFI/OC/config.plist`，最终为 layout 35 + BrightnessKeys、无 `alcverbs=1`（Plan J）。`configs/current/config.plist` = `configs/golden/planJ-final-audio35-brightnesskeys.plist`；修改前备份在 `configs/history/config-planI-debugverbs-audio35-actual.plist`。
- 固定 layout 35 可避免反复换布局，但不保证能消除重启后设备延迟枚举；延迟枚举与“设备已出现但内置扬声器无声”应分别排查。

### 用户补充观察（2026-12-23，收到时间待补）

- 每次重启后，开机初期有一段时间系统不能识别音频设备。
- 之后/当前能识别音频设备，但内置扬声器没有声音。
- Ubuntu 下内置扬声器也无声。
- macOS 下耳机孔连接外置音箱可以正常出声；用户当前播放视频确认声音来自耳机孔外接音箱。
- 该结果支持“不是所有音频输出都失效”；Linux codec 拓扑中耳机与内置扬声器使用不同 DAC/pin/mixer 路径，因此耳机孔正常不能证明内置扬声器功放和喇叭正常。

## 本轮配置与边界

- 项目快照 `configs/current/config.plist` 当前为最终日常配置：`alcid=35`、`layout-id=35`、无 `alcverbs=1`，`BrightnessKeys.kext` 保持启用。
- 对应备份：`configs/golden/planJ-final-audio35-brightnesskeys.plist`；修改前带 `alcverbs=1` 的诊断配置在 `configs/history/config-planI-debugverbs-audio35-actual.plist`。
- 2026-12-23 17:10 已挂载并核对/更新实际 EFI 配置；该轮挂载前曾因 `kDAReturnNotPermitted` 失败，后经管理员授权成功。
- `alc-verb` 临时工具：`/private/var/folders/_z/98dzj0z52s7f1qjfrgxj49lw0000gn/T/opencode/alcverb/alc-verb`。该路径为临时目录，不保证重启/清理后仍存在。

## 用户确认的听音结果

- 初次 GPIO 测试时用户切换到了蓝牙耳机，该轮不能用于判断内置扬声器。
- 之后确认 macOS 默认输出为内置扬声器、系统音量 100、未静音；用户准备好后播放：
  - 5 声 Ping：完全无声。
  - 约 16:35 的多段 GPIO/amp 测试：用户确认完全无声。
  - 约 16:44 的 GPIO 重测（此前已尝试解除 pin/mixer 静音）：用户确认完全无声。
- 测试期间用户确认听的是内置扬声器；不是仅根据 `afplay` 成功就推断扬声器工作。

## Codec / 输出状态观察

- AppleALC `ALCUserClientProvider` 已出现，先前状态为 `ReadyForALCVerbs=Yes`，可在线读写 HDA verbs。
- 正确读 amp 后观察到：
  - DAC `0x02` output amp：左右均 `0x57`。
  - Speaker pin `0x14` output amp：起初读到 `0x80`（mute），写入 `0x00` 后左右均为 `0x00`。
  - Mixer `0x0c` 输入 index 0（连到 DAC `0x02`）amp：起初读到 `0x80`（mute），写入 `0x00` 后 index 0 读为 `0x00`。不要把 index 1 的 `0x80` 当作当前扬声器路径；该输入不是此处选中的 DAC 路径。
  - Pin `0x14`：pin control `0x40`（输出），EAPD `0x02`；connection selector 为 0。
  - Mixer `0x0c` connection selector 为 0。
  - 播放期间 DAC `0x02` stream format `0x4031`、converter control `0x10`；AppleHDAEngineOutput `IOAudioEngineState=1` 且有活动 client。
- 上述读数和 AppleHDA 引擎活动说明系统端有输出活动，但不能单独证明模拟功放/扬声器实际发声。
- 先前误把 `0xb0c` 用作 verb 进行 amp 查询，得到的零值无效；后续已改用 `alc-verb` 正确 amp GET 形式，并在线解除 `0x14` 与 `0x0c` index 0 的静音。
- 曾试过 `0x02` DAC amp 写值以及 `0x14`/`0x0c` unmute，播放 Ping 仍无声。不要将早期那批错误 GET 的结果用于诊断。

## GPIO 与在线修改

- Codec GPIO 状态曾按多组组合切换，包括：
  - all-high：mask/dir/data `7/7/7`
  - GPIO2 高：`5/5/4`
  - GPIO0 高：`1/1/1`
  - all-low：`7/7/0`
  - baseline：`1/1/0`
- 两轮用户确认有效的内置扬声器测试中，各段均无声，未找到某个 GPIO 状态能恢复声音。
- 最后一轮后 GPIO 已设回 baseline：mask `1`、direction `1`、data `0`。
- Amp unmute / DAC 写入是本次启动中的在线修改，没有持久化进 EFI；重启通常会由 codec/AppleALC 重新初始化。不要现在据此生成 `alc-verbs` 持久化配置。

## 下一步（优先）

1. 如需复测，进入 Ubuntu/Linux，断开蓝牙音频、选择内置模拟输出，音量调高，运行一次内置扬声器测试，例如：
   ```bash
   speaker-test -D plughw:0,0 -c 2 -t sine -l 1
   ```
   若设备号不同，先查看 `aplay -l` 并替换 `0,0`。
2. **已知测试结果：Linux 内置扬声器无声；macOS 耳机孔外接音箱有声。**Linux 历史 `alsa.txt` 中 Speaker Playback Switch 为 on、Speaker Playback Volume 为 87/87、Master switch 为 on、PCM 为 252/255、Auto-Mute 为 Disabled；但这只是先前采集值，不是本次播放时读数。下一步若能进入 Linux，采集播放期间 `amixer`/codec dump，并确认实际选中的模拟输出与 Speaker 控件。
3. 如播放期间 ALSA 控件未静音且目标 codec path 已运行，重点检查内置功放使能 GPIO/供电、BIOS 音频设置及内置扬声器/线缆；涉及拆机时断电并由有经验者处理。
4. 重启后音频设备延迟出现仍需单独记录发生时长、是否自行恢复；不要把它与“设备出现但内置扬声器无声”混为同一个问题。
5. 结果未明确前不要做更多随机 verb 写入，不要删改 EFI 配置；任何 EFI 修改前先备份并校验。

## 已有参考资料

- Linux 原始 codec dump：`diagnostics/audio-diag/card0_codec#0.txt`
- 早期 macOS 采集：`diagnostics/audio-diag/macos-audio-20261223-155554.txt`
- Layout 分析：`diagnostics/audio-diag/layout-analysis.md`
