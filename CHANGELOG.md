# Changelog — IndigOS RG34XXSP Port (v2.2)

Complete record of every modification made to adapt IndigOS (originally targeting Anbernic RG35XX Pro) to the **Anbernic RG34XXSP** across both DRAM variants (**LPDDR4 1.1 V** and **LPDDR3 1.2 V**) and both LCD panel revisions (**v1** and **v2**).

---

## 1. Bootloader (U-Boot 2026.01) & DRAM Variant Support
- **Added LPDDR4 1.1 V U-Boot configuration (`br2-external/board/rg34xx-sp/uboot-lpddr4.defconfig`):**
  - Enabled `CONFIG_SUNXI_DRAM_H616_LPDDR4=y`, `CONFIG_AXP_DCDC3_VOLT=1100`, and upstream H700 LPDDR4 PHY/ODT timings (`DX_ODT=0x08080808`, `DX_DRI=0x0e0e0e0e`, `CA_DRI=0x0e0e`, `ODT_EN=0x7887bbbb`, `TPR6=0x40808080`, `TPR10=0x402f6633`, `TPR11=0x1b1f1e1c`, `TPR12=0x06060606`) for original 2 GB RG34XXSP units.
- **Preserved LPDDR3 1.2 V U-Boot configuration (`br2-external/board/rg34xx-sp/uboot-lpddr3.defconfig`):**
  - Kept `CONFIG_SUNXI_DRAM_H616_LPDDR3=y`, `CONFIG_AXP_DCDC3_VOLT=1200`, and LPDDR3 timings for later revised 1 GB RG34XXSP units.
- **Split U-Boot TF2 / DRAM voltage patches to prevent LPDDR4 overvolting:**
  - `br2-external/board/rg34xx-sp/patches/uboot/0003-rg34xx-enable-mmc2-tf2-boot.patch`: Enables `mmc0` / `mmc2` TF2 support while keeping upstream `reg_dcdc3` at `1100000` µV (1.1 V) for LPDDR4 builds.
  - `br2-external/board/rg34xx-sp/patches-lpddr3/uboot/0005-rg34xx-lpddr3-dcdc3-1v2.patch`: Overrides `reg_dcdc3` to `1200000` µV (1.2 V) exclusively when building `rg34xxsp_lpddr3_defconfig`.
- **Added automatic v1 / v2 LCD panel detection in U-Boot (`br2-external/board/rg34xx-sp/patches/uboot/0004-sunxi-rg34xxsp-panel-dt-selection.patch`):**
  - Adds `CONFIG_ANBERNIC_RG34XXSP_DT_SELECTION`, `CONFIG_ANBERNIC_RG34XXSP_DT_PE6_LOW`, and `CONFIG_ANBERNIC_RG34XXSP_DT_PE6_HIGH`.
  - In `misc_init_r()`, mirrors stock Anbernic U-Boot: pulses LCD reset `PI14` (high 15 ms → low 50 ms → high 100 ms), enables pull-up on `PE6`, reads `PE6`, and sets `fdtfile` to the v1 (`PE6=0`) or v2 (`PE6=1`) DTB matching that build's DRAM variant.
  - Enabled `CONFIG_HUSH_PARSER=y` and updated `CONFIG_BOOTCOMMAND` (plus `extlinux.conf` with `FDTDIR /` and `boot.cmd`) to load `/override.dtb` first if present on `BOOT`, otherwise load `/${fdtfile}` automatically.

---

## 2. Linux Kernel 7.3.5, Display Panel Driver & Firmware
- **Added generic MIPI-DPI/SPI panel driver patch:**
  - `br2-external/board/rg34xx-sp/patches/linux/0110-v2_20250226_kikuchan98_drm_panel_add_generic_mipi_panel_driver.patch` (from ROCKNIX / Hironori Kikuchi, with `drivers/gpu/drm/panel/Kconfig` hunk context refreshed for Linux 7.3.5), enabling `panel-mipi-dpi-spi` for the RG34XXSP's 3.4" 720×480 3:2 SPI-initialized RGB/DPI panel.
- **Added LCD0 suspend pad release patch:**
  - `br2-external/board/rg34xx-sp/patches/linux/0162-pinctrl-sunxi-release-the-lcd0-pads-while-the-panel-is-off.patch` (measured on RG34XXSP), setting `PD0`–`PD27` to `io_disabled` when the panel turns off in sleep to avoid driving an unpowered display.
- **Added status LED color fix:**
  - `br2-external/board/rg34xx-sp/patches/linux/0901-dts-rg35xx-2024-fix-led-1-color.patch` (fixes `led-1` on `PI11` from green to red).
- **Bundled both RG34XXSP panel initialization firmware blobs:**
  - `br2-external/board/rg34xx-sp/rootfs-overlay/lib/firmware/panels/anbernic,rg34xx-sp-panel.panel` (v1 BOE/NV3052C-family, 562 bytes)
  - `br2-external/board/rg34xx-sp/rootfs-overlay/lib/firmware/panels/anbernic,rg34xx-sp-v2-panel.panel` (v2 GC9703-family, 826 bytes)
- **Fixed firmware loading without an initramfs (`br2-external/board/rg34xx-sp/linux.fragment` + `S05panel`):**
  - Switched `CONFIG_DRM_PANEL_NEWVISION_NV3052C` off and enabled `CONFIG_DRM_PANEL_MIPI=m` (module) so `panel-mipi`'s synchronous `request_firmware()` runs after `/dev/mmcblk0p2` ext4 rootfs mounts instead of failing with `-ENOENT` during early boot.
  - Added `br2-external/board/rg34xx-sp/rootfs-overlay/etc/init.d/S05panel` to `modprobe panel-mipi` early at boot and wait up to 2 s for `/dev/fb0` before drawing the boot splash.
  - Explicitly enabled `CONFIG_KEYBOARD_GPIO_POLLED=y` and `CONFIG_RTC_DRV_PCF8563=y` in `linux.fragment`.

---

## 3. Device Trees (`br2-external/board/rg34xx-sp/dts/allwinner/`)
- **Created shared base `sun50i-h700-anbernic-rg34xx-sp-common.dtsi`:**
  - Inherits mainline `sun50i-h700-anbernic-rg35xx-sp.dts` (instead of `rg35xx-plus.dts`), bringing in the clamshell magnetic Hall lid switch (`gpio-keys-lid` on `PE7`, `EV_SW` / `SW_LID`, `wakeup-source` on lid open) and external `nxp,pcf8563` RTC on `&r_i2c` (`0x51`).
  - Flipped right analog stick `abs-range` on `axis@2` (`ABS_RX`: `<0 4096>`) and `axis@3` (`ABS_RY`: `<4096 0>`) to match RG34XXSP's 180°-rotated right stick orientation relative to RG35XX Pro.
  - Retains dual analog sticks + `L3`/`R3` (`PE8`/`PE9`), 100 Hz polled gamepad GPIOs, PWM0 backlight on `PD28`, `sun4i-codec` + `reg_cldo1` amplifier, and `mmc0`/`mmc2` TF1/TF2 support.
- **Created 4 variant `.dts` files compiled into every kernel build:**
  - `sun50i-h700-anbernic-rg34xx-sp.dts` (LPDDR4 1.1 V + v1 panel)
  - `sun50i-h700-anbernic-rg34xx-sp-v2-panel.dts` (LPDDR4 1.1 V + v2 panel)
  - `sun50i-h700-anbernic-rg34xx-sp-lpddr3.dts` (LPDDR3 1.2 V + v1 panel)
  - `sun50i-h700-anbernic-rg34xx-sp-lpddr3-v2-panel.dts` (LPDDR3 1.2 V + v2 panel)

---

## 4. Clamshell Lid Sleep, Gamepad Daemon & Launcher (`br2-external/package/rg34xx-launcher/`)
- **Renamed package and binaries from `rg35xx-*` to `rg34xx-*`** (`rg34xx-launcher`, `rg34xx-pad`, `BR2_PACKAGE_RG34XX_LAUNCHER`).
- **Added Hall-sensor clamshell lid sleep/wake in `rg34xx-pad.c`:**
  - Added `find_lid_input()` matching `gpio-keys-lid` or any evdev device advertising `EV_SW` + `SW_LID`.
  - Grabs (`EVIOCGRAB`) and polls the lid switch alongside gamepad buttons, analog sticks, volume keys, and power button.
  - Triggers `s2idle` (`trigger_sleep()`) on `SW_LID == 1` (lid closed) when `/roms/config/lid_sleep` is enabled (default ON), drains power and lid bounce events after wake, and applies a 1.5 s cooldown.
  - Renamed virtual uinput gamepad to `"Anbernic RG34XXSP Gamepad"` (`0x1209:0x3400`).
- **Updated `rg34xx-launcher.c`:**
  - Added **Lid Close Sleep `[ON/OFF]`** setting in **Settings & Themes** (persisted to `/roms/config/lid_sleep`).
  - Updated virtual gamepad detection (`"Anbernic RG34XXSP Gamepad"`), DraStic SDL filter (`0x1209/0x3400`), `/tmp/rg34xx-*` paths, `/usr/bin/rg34xx-wifi`, and RG34XXSP UI strings.

---

## 5. Userspace, 720×480 Display Config, Buildroot & Packaging
- **Buildroot configuration (`br2-external/`):**
  - Renamed external tree to `RG34XXSP` (`external.desc`, `external.mk`, `Config.in`) and board directory to `br2-external/board/rg34xx-sp/`.
  - Added two unified Buildroot defconfigs: `rg34xxsp_lpddr4_defconfig` and `rg34xxsp_lpddr3_defconfig`, with matching `genimage-lpddr4.cfg` and `genimage-lpddr3.cfg` staging both v1 and v2 DTBs on the FAT32 `BOOT` partition.
  - Updated hostname (`rg34xxsp`), login issue banner, and default root password (`rg34xx`).
- **RetroArch 720×480 (3:2) & autoconfig updates:**
  - Updated `retroarch.cfg`: `custom_viewport_width = "720"` (from `"640"`) and `video_aspect_ratio = "1.500000"` (from `"1.333300"`).
  - Renamed and updated udev autoconfig (`Anbernic RG34XXSP Gamepad.cfg` and `gpio-keys-gamepad.cfg`) and udev rules (`99-rg34xx-gamepad.rules`).
- **Init scripts & helpers:**
  - Added `S05panel`, renamed & updated `S90rg34xx-setup` (re-centered 90-column boot splash for 720×480, added `hwclock -s` sync from external PCF8563 RTC), `S92rg34xx-pad`, `inittab`, `rg34xx-wifi`, `post-build.sh`, and `build.sh` (`indigos-builder`).

---

## 6. Upstream IndigOS v1.2 Feature Sync & RG34XXSP Adaptations
- **Graphical Boot Splashes & Live Loading Bar (`rg34xx-splash`):**
  - Ported `rg34xx-splash.c` + `stb_image.h` into `br2-external/package/rg34xx-launcher/src/`, added build/install rules (`-lm`) to `rg34xx-launcher.mk`, and placed all 5 built-in splash JPEGs under `br2-external/board/rg34xx-sp/rootfs-overlay/usr/share/indigos/splashes/`.
  - Wired `rg34xx-splash` progress updates (`15%` → `100%`) into `S90rg34xx-setup` and `S92rg34xx-pad` while retaining the RG34XXSP 90-column TTY fallback.
- **Launcher v1.2 Features (`rg34xx-launcher.c`):**
  - Merged built-in Game Browser, `* Favorites`, per-game Core Picker, 5-game Quick-Resume switcher, CPU Power Profiles (`battery`/`balanced`/`performance`), Save & Config Backup tool, Custom RTC + manual SNTP sync, and 2-page Controls & Custom Splash Guide.
  - Preserved RG34XXSP **Lid Close Sleep `[ON/OFF]`** inside the expanded Settings menu, kept all `rg34xx-*` binary/status paths and `0x1209/0x3400` DraStic SDL filters (including the new Game Browser DraStic launch path), updated SSH password (`rg34xx`) and custom splash guidance (`720×480` 3:2), and updated `apply_system_clock()` to persist custom/NTP time to the external `PCF8563` RTC (`/dev/rtc1`) as well as `/dev/rtc0`.
- **Init Script & RetroArch Polish:**
  - Ordered `S90rg34xx-setup` to sync from the external `PCF8563` RTC (`/dev/rtc1` / `/dev/rtc0`) *before* the `< 2020` `saved_time` fallback check, and added CPU Power Profile application on boot.
  - Added the `udevadm trigger` / `udevadm settle` cold-boot gamepad race fix to `S92rg34xx-pad`.
  - Placed `0003-gfx-widgets-handheld-sizing-and-translucency.patch` in `br2-external/board/rg34xx-sp/patches/retroarch/` and merged the `retroarch.cfg` font/opacity tweaks while preserving `720×480` / `1.500000` display settings.
  - Adapted `README.md`, `TECHNICAL.md`, and `LICENSE` for IndigOS v1.2 on Anbernic RG34XXSP.

---

## 7. Upstream IndigOS v2.0 & v2.1 Sync & RG34XXSP Adaptations
- **Full Graphical `/dev/fb0` Launcher UI (`rg34xx-launcher`, `fb_ui.h`, `stb_truetype.h`, `minigames.h`):**
  - Ported the complete IndigOS v2.0/v2.1 graphical framebuffer UI, live UI text scaling (`Compact`/`Standard`/`Large`), 12h/24h clock, Boot to Last Game, Auto Save & Load State, Surprise Me! random picker, graphical Wi-Fi/Backups/Clock/Controls Guide/System Info/Input Tester/Power modals, PortMaster & Ports menu, and 5 hidden IndigOS Games.
  - Adapted `minigames.h` horizontal board centering (`g_ui.w`) and `show_controls_guide` / `show_sysinfo` layout widths for the RG34XXSP's **720×480** screen.
  - Preserved all RG34XXSP specifics: **Lid Close Sleep `[ON/OFF]`** inside the new graphical Settings menu, external `PCF8563` RTC (`/dev/rtc1` + `/dev/rtc0`) writes in `apply_system_clock()`, `"Anbernic RG34XXSP Gamepad"`, `0x1209/0x3400` SDL filters across DraStic and PortMaster launches, `/tmp/rg34xx-*`, `/usr/bin/rg34xx-{wifi,splash}`, `rg34xx` SSH password, `Power/Lid` sleep hint, and `720×480` 3:2 splash guidance.
  - Added `-lm` to `rg34xx-launcher` build rules in `rg34xx-launcher.mk` and bundled `/usr/share/indigos/ui/icon.png`.
- **Synced Neon RetroArch Ozone Themes:**
  - Added `br2-external/board/rg34xx-sp/patches/retroarch/0004-ozone-indigos-themes.patch`, all 6 `indigos_*` Ozone asset directories under `rootfs-overlay/usr/share/retroarch/assets/ozone/png/`, and updated `retroarch.cfg` default `ozone_menu_color_theme = "14"` while preserving `720×480` / `1.500000` display settings.
- **Hardware Face-Button (`X`/`Y`) & Right Analog Stick Calibration Fixes:**
  - Added the upstream `rg35xx-2024.dts` `PA2=X` / `PA3=Y` pin-swap fix to `sun50i-h700-anbernic-rg34xx-sp-common.dtsi`.
  - Merged the v2.1 `rg34xx-pad.c` dual-range ADC calibration (`0..4096` and `-4096..0`) and corrected sign inversions (`ABS_Y` and `ABS_RX` negated; `ABS_X` and `ABS_RY` direct) while keeping RG34XXSP's `+2048` fallback resting center for `ABS_RX` and clamshell Hall-sensor `SW_LID` handling.
- **Dual Edition (Lite + PortMaster) & LLVM-Free Mesa Panfrost:**
  - Added `rg34xxsp_lpddr4_portmaster_defconfig` and `rg34xxsp_lpddr3_portmaster_defconfig` (`640M` ext4 rootfs + full `aarch64` PortMaster runtime) alongside the existing `512M` Lite defconfigs.
  - Ported `portmaster-hooks/` into `br2-external/board/rg34xx-sp/portmaster-hooks/` and adapted `mod_IndigOS.txt` + `indigos_gamecontrollerdb.txt` for `Anbernic RG34XXSP Gamepad` (`0x1209/0x3400`, SDL2 CRC16 GUID `03002b03091200000034000001000000` + legacy zero-CRC entry).
  - Enabled LLVM-free Mesa Panfrost (`-Dllvm=disabled`) in `br2-external/external.mk`, added `/etc/os-release`, `libLLVM*`/`libSPIRV-Tools*` cleanup, `libtinfo.so.6` symlink, and PortMaster hook installation in `post-build.sh`, and wired PortMaster boot hook syncing in `S90rg34xx-setup`.
  - Updated `extlinux.conf`, `boot.cmd` (`rw`), `fstab` (`/dev/mmcblk0p2`), `rg34xx-wifi`, `LICENSE`, `screenshots/`, `README.md`, and `TECHNICAL.md` for IndigOS v2.1 while preserving the RG34XXSP AI disclaimer and untested-build warnings.

---

## 8. Upstream IndigOS v2.2 Sync, License Update & RG34XXSP Adaptations
- **~3-Second Fast Boot & Dual-SD (`TF1 + TF2`) Smart Mount (`S90rg34xx-setup` & `post-build.sh`):**
  - Ported `mount_fat_smart()` and the `/etc/indigos-clean` clean-shutdown sentinel (seeded in `post-build.sh`, written on clean `stop`) so clean boots skip unconditional `fsck.fat -a` scans while dirty/unclean boots still auto-repair safely.
  - Added automatic FAT32/exFAT TF2 detection and mounting at `/roms2` alongside TF1 `/roms`, plus asynchronous background `zram0`, ALSA codec unmute, and diagnostic log initialization.
  - Preserved RG34XXSP's external `PCF8563` RTC (`/dev/rtc1` + `/dev/rtc0`) clock restore, `rg34xx-splash`, 90-column TTY fallback, and `/tmp/rg34xx-{vol,bright}` paths.
- **On-Device Wi-Fi Scanner, 720×480 On-Screen Keyboard & Live Connection Steps (`rg34xx-wifi`, defconfigs, `rg34xx-launcher.c`):**
  - Enabled `BR2_PACKAGE_IW=y` across all 4 Buildroot defconfigs (`rg34xxsp_lpddr4_defconfig`, `rg34xxsp_lpddr4_portmaster_defconfig`, `rg34xxsp_lpddr3_defconfig`, `rg34xxsp_lpddr3_portmaster_defconfig`).
  - Ported `rg34xx-wifi scan` (ephemeral radio off), `wait_wlan0`, open-network (`__OPEN__`) support, 0.2s `iw dev wlan0 link` polling, faster `udhcpc` retries, and `[1/4]` → `[4/4]` live progress output while keeping `RG34XXSP` hostname and `rg34xx` SSH password.
  - Ported the 3-page graphical on-screen keyboard (`ui_osk_prompt`) centered dynamically via `g_ui.w` for the RG34XXSP's 720×480 screen.
- **Dual-SD Library, Graphical SD Card Transfer, Hardware RAM Test & Reorganized Settings (`rg34xx-launcher.c`, `fb_ui.h`):**
  - Ported merged `TF1 + TF2` game scanning (`SD2` badges + 1-level subfolder support), auto-mirrored `/roms2/backups/`, graphical `SD Card Transfer (TF1 <-> TF2)` with pure-C `relink_moved_paths()`, the red `LOW XX%` top-bar pill (`fb_ui.h`), Hardware RAM Health Test (`run_ram_health_test()`, adapted for RG34XXSP LPDDR4/LPDDR3 & repo URL), `Browse Games` at Home Row 0, and categorized Settings (`System` / `Customization` / `Game Options` / `Wi-Fi & SSH/SFTP`).
  - Preserved RG34XXSP **Lid Close Sleep `[ON/OFF]`** inside `Settings -> System` (with 8-row scrolling window for 9 items), external `PCF8563` RTC writes in `apply_system_clock()`, `0x1209/0x3400` SDL filters, `720×480` layout geometry, and `rg34xx-*` paths.
- **4-Layer Low-Battery Watcher & LED Fix (`rg34xx-pad.c`):**
  - Ported battery polling (`≤15%` / `≤10%` / `≤5%` RetroArch UDP `SHOW_MSG` toasts, LED warning/urgent blinking, and `≤3%` auto-save clean poweroff) while preserving Hall-sensor `SW_LID` clamshell sleep and targeting `/sys/class/leds/red:status/brightness` (matching `0901-dts-rg35xx-2024-fix-led-1-color.patch`, with fallback to `green:status`).
- **PortMaster OpenAL Audio & License Update:**
  - Added tuned `/etc/openal/alsoft.conf` (`period_size = 2048`, `periods = 4`, `mmap = false`) in `post-build.sh` on PortMaster Edition builds (removed on Lite) and updated `/etc/os-release` to `IndigOS 2.2`.
  - Adopted upstream's **CC BY-NC-SA 4.0** license (`LICENSE`, `rg34xx-launcher.mk`, `README.md`) while preserving upstream `drugarius` attribution and RG34XXSP's AI disclaimer & untested-build warnings.
  - Updated `.github/workflows/build-release.yml` for `v2.2` and folded in the Stage 1 `du -sh` / checkpoint pruning / `compression-level: 0` / empty-array fixes (superseding PR #7).


