# configs 说明

- `current/config.plist`：本次归档时 EFI 分区实际生效配置的副本（2026-12-23 15:23）。
- `golden/`：
  - `planD-edid.plist`：内屏点亮成功（合成 EDID 注入）的配置；`alcid=3`、带 `-v`。
  - `planC-hdmi.plist`：仅外接 HDMI 可用时的配置。
  - `vesa.plist`：`-igfxvesa` 保底配置。
  - `current-20261223-1523.plist`：15:23 实际配置快照（显示正常；已移除 `-v`、`alcid=35`，用户报告无音频设备）。
  - `planF-audio33.plist`：15:28 起的生效配置 = 上一项仅改 `alcid=33` + `layout-id=33`（待重启验证）。
- `history/`：其余测试配置（Plan A/B、`planE-audio11/21/33/35/36`、去 verbose 前备份等）。

正式生效路径仍是 `<EFI 分区>/EFI/OC/config.plist`；改配置前请先新增 `config-planX-*.plist` 备份。
