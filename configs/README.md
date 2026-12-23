# configs 说明

- `current/config.plist`：当前 EFI 生效配置的脱敏副本。
- `golden/`：
  - `planG-brightnesskeys.plist`：当前配置 = layout 33 音频 + BrightnessKeys.kext（待验证）。
  - `planF-audio33.plist`：layout 33 音频候选（无 BrightnessKeys）。
  - `planD-edid.plist`：内屏点亮成功（合成 EDID 注入）的配置；`alcid=3`、带 `-v`。
  - `planC-hdmi.plist`：仅外接 HDMI 可用时的配置。
  - `vesa.plist`：`-igfxvesa` 保底配置。
  - `current-20261223-1523.plist`：早期快照（显示正常、`alcid=35`）。
- `history/`：其余测试配置（Plan A/B、`planE-audio11/21/33/35/36`、去掉 `-v` 前备份等）。

所有提交到仓库的配置均已替换 SMBIOS 敏感字段（`SystemSerialNumber` / `MLB` / `SystemUUID` / `ROM`）为占位符。
正式生效路径仍是 `<EFI 分区>/EFI/OC/config.plist`；改配置前请先新增 `config-planX-*.plist` 备份。
