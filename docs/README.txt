Hackintosh build - Lenovo QiTian A7400 AIO (i3-6100 / HD 530 / H110)
OpenCore 1.0.8 + macOS Monterey 12.7.6 recovery (iMac17,1 SMBIOS)

[2026-12-23 SECOND FIX: black screen after verbose]
Kernel no longer panics (no panic-*.txt); screen went black when graphics loaded.
 - Added boot-args: agdpmod=vit9696 igfxagdc=0 igfxonln=1
   (iMac17,1 SMBIOS + iGPU-only AGDP black screen on Monterey,
    acidanthera/bugtracker#1807)
 - Added and enabled SSDT-PNLF.aml (Skylake eDP backlight control)
 - Changed iGPU connector con0 type from LVDS to eDP/DP (00040000)
   via framebuffer-patch-enable / framebuffer-con0-enable / framebuffer-con0-type
 Current boot-args:
   -v keepsyms=1 alcid=3 debug=0x100 agdpmod=vit9696 igfxagdc=0 igfxonln=1
 If still black: try temporary boot-arg -igfxvesa to reach the installer
 (no acceleration), and check the new opencore-*.txt in EFI root.

[2026-12-23 FIXED CONFIG]
Two boot-problem mistakes in the previous config were fixed:
 1. Booter quirks were set for a new MAT-capable firmware
    (EnableWriteUnprotector=false, RebuildAppleMemoryMap=true,
     SyncRuntimePermissions=true). This 2017 AMI BIOS (M18KT19A) is an old
    Skylake firmware, which commonly panics early with those settings.
    Changed to the Dortania Skylake values:
      EnableWriteUnprotector = true
      RebuildAppleMemoryMap = false
      SyncRuntimePermissions = false
 2. iGPU device-id was byte-swapped: <GRIAAA==> = 19 12 00 00 = 0x1219,
    not 0x1912. device-id injection was removed so the native HD 530
    (0x1912) is used. AAPL,ig-platform-id 0x19160000 is kept because the
    internal AIO panel is eDP (mobile LVDS connector framebuffer).
    Note: Linux firmware reserves 256 MB for the iGPU, so DVMT is fine
    and no framebuffer-stolenmem patch is needed.

Diagnostics enabled for the next attempt:
 - Misc->Debug->ApplePanic = true : kernel panic log is saved to the EFI
   partition root as /panic-YYYY-MM-DD-HHMMSS.txt.
 - Misc->Debug->Target = 67 : OpenCore log saved to EFI partition root as
   /opencore-YYYY-MM-DD-HHMMSS.txt.
 - PanicNoKextDump = false : full kext list in panic output.
Boot-args remain: -v keepsyms=1 alcid=3 debug=0x100

Partitions on internal NVMe:
 p1 300M  FAT32 "EFI"      -> OpenCore bootloader (Boot0002 "OpenCore")
 p2 2G    FAT32 "RECOVERY" -> com.apple.recovery.boot + backup/EFI + this file
 p3 236G  RAW (NOT APFS yet!) -> erase as APFS in Disk Utility, install here

INSTALL STEPS
 1. Boot the internal disk's OpenCore entry. Current UEFI BootOrder puts the
    external Ubuntu USB disk first, so press the one-time boot menu key
    (F12 on Lenovo) and choose "OpenCore", or unplug the external Ubuntu disk.
 2. OpenCore picker -> "macOS Base System (dmg)".
 3. Disk Utility -> Show All Devices -> select the 236 GB partition
    (NOT the 300 MB EFI or 2 GB RECOVERY partitions) -> Erase:
    APFS, GUID Partition Map, name "Macintosh HD".
 4. Quit Disk Utility -> Install macOS Monterey -> choose Macintosh HD.
 5. After reboots pick "macOS Installer" then "Macintosh HD".

IF IT STILL PANICS
 Take a photo of the panic text AND reboot into Ubuntu, mount nvme0n1p1
 (EFI partition), and send:
   /panic-*.txt  and  /opencore-*.txt  (EFI partition root)
 Those files are now created automatically by OpenCore.

Audio note: codec is Realtek ALC233. Current layout-id/alcid is 3.
 If audio is silent later, try alcid=13/17/27/29/32/33.
A backup of the fixed EFI is in /backup/EFI on this partition.
The original pre-fix EFI is preserved in the Ubuntu project folder:
/home/fushuqian/桌面/Hackintosh/EFI-original

[2026-12-23 NOTE FOR LINUX MAINTENANCE AGENT]
A detailed note (Chinese) has been written to the EFI partition root:
  <EFI partition>/HACKINTOSH-NOTES.md   (copy: <RECOVERY partition>/HACKINTOSH-NOTES.md)

Plan A has been applied to <EFI partition>/EFI/OC/config.plist:
 - boot-args: -v keepsyms=1 alcid=3 debug=0x100 agdpmod=vit9696 igfxonln=1 igfxagdc=0
 - removed IGPU framebuffer-con0-* and framebuffer-patch-enable (con0-type=00040000 was wrong)
 - kept AAPL,ig-platform-id=00001619
Known-good VESA fallback config: <EFI partition>/EFI/OC/config-vga.plist
If the next boot is black: mount the EFI partition in Linux and copy
  EFI/OC/config-vga.plist -> EFI/OC/config.plist
then read HACKINTOSH-NOTES.md for the full diagnosis and next tests.

[2026-12-23 LATEST STATUS — Plan B also failed, VESA diagnostics active]
- Plan A (0x19160000, no connector patch, AGDP args) -> black internal + no HDMI.
- Plan B #1 (0x19120000, no connector patch, same boot-args) -> still black both displays.
- Actual EFI config has been restored to VESA fallback (config-vga.plist):
  boot-args = -v keepsyms=1 alcid=3 debug=0x100 -igfxvesa
- Why: collect macOS diagnostic logs from the failed native boots before further blind tests.
- On macOS VESA desktop run:
    sudo diskutil mount disk0s1
    bash /Volumes/EFI/diag-gpu.sh
  Then reboot to Ubuntu, mount nvme0n1p1 and read /gpu-diag.txt
  together with /HACKINTOSH-NOTES.md (must be read first).
- Backups: EFI/OC/config-planA.plist, EFI/OC/config-planB-19120000.plist
- Latest notes copy: RECOVERY/HACKINTOSH-NOTES.md (mirrored to EFI/HACKINTOSH-NOTES.md)

[2026-12-23 Plan D: synthetic EDID injected]
- Linux sysfs eDP EDID is 0 bytes; original dump-edid.sh fails. HDMI EDID is 384 bytes.
- Generated valid 128-byte synthetic EDID from Linux's active 1600x900@59.82 mode:
  RECOVERY/edp-edid.bin (also .hex/.b64), validated with edid-decode.
- Plan D = Plan C + DeviceProperties AAPL00,override-no-connect = synthetic EDID.
- Active config: EFI/OC/config.plist = config-planD-edid.plist. ocvalidate passed.
- Reboot to test internal eDP; HDMI should remain working. See PLAN-D-README.md.
