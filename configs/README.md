# configs 说明

- `current/config.plist`：最近同步的实际 EFI 配置脱敏副本；修改前仍须读取实际 EFI 分区上的 `config.plist`。2026-12-23 17:10 已应用 Plan J：layout 35 + BrightnessKeys，无 `alcverbs=1`。
- `golden/`：
  - `planJ-final-audio35-brightnesskeys.plist`：当前生效的最终日常配置（layout 35 + BrightnessKeys，无 `alcverbs=1`）。
  - `config-planI-debugverbs-audio35.plist`：历史诊断快照，带 `alcverbs=1`。
  - `planH-audio35-brightnesskeys.plist`：较早的 layout 35 对照快照；注意 EFI 分区上同名旧文件内容实际为 layout 33，勿混用。
  - `planG-brightnesskeys.plist`：layout 33 音频 + BrightnessKeys.kext。
  - `planF-audio33.plist`：layout 33 音频候选（无 BrightnessKeys）。
  - `planD-edid.plist`：内屏点亮成功（合成 EDID 注入）的配置；`alcid=3`、带 `-v`。
  - `planC-hdmi.plist`：仅外接 HDMI 可用时的配置。
  - `vesa.plist`：`-igfxvesa` 保底配置。
  - `current-20261223-1523.plist`：早期快照（显示正常、`alcid=35`）。
- `history/`：其余测试配置（Plan A/B、`planE-audio11/21/33/35/36`、去掉 `-v` 前备份、`config-planI-debugverbs-audio35-actual.plist` 等）。

音频后续诊断记录：`../diagnostics/audio-diag/macos-audio-followup-20261223.md`。

所有提交到仓库的配置均已替换 SMBIOS 敏感字段（`SystemSerialNumber` / `MLB` / `SystemUUID` / `ROM`）为占位符。
正式生效路径仍是 `<EFI 分区>/EFI/OC/config.plist`；改配置前请先新增 `config-planX-*.plist` 备份。
