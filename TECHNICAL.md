# IndigOS Technical Reference & Architecture Notes (Anbernic RG34XXSP)

This document is the deep-dive companion to [README.md](README.md) and [CHANGELOG.md](CHANGELOG.md) for Linux developers, Buildroot tinkerers, and anyone curious about how IndigOS works under the hood on the **Anbernic RG34XXSP** (Allwinner H700, 2 GB LPDDR4 / 1 GB LPDDR3, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2).

---

## 1. Software Stack & Versions

| Layer | Component | Details |
| :--- | :--- | :--- |
| **TF-A** | ARM Trusted Firmware `v2.12.0` | `sun50i_h616` BL31 |
| **Bootloader** | Mainline U-Boot `2026.01` | Dedicated LPDDR4 1.1 V (`uboot-lpddr4.defconfig`) and LPDDR3 1.2 V (`uboot-lpddr3.defconfig`) builds, automatic v1/v2 LCD panel DTB selection via `PI14`/`PE6` strap (+ `/override.dtb`), TF1 & TF2 boot, AXP717 charge-only boot patch |
| **Kernel** | Mainline Linux `7.3.5` | Open-source H700 patches (ROCKNIX / linux-sunxi): `panel-mipi` generic MIPI-DPI/SPI driver (module loaded via `S05panel`), LCD0 suspend pad release (`PD0`–`PD27`), Mali-G31 GPU OPP, H616 PWM backlight (`PD28`), AXP717 PMIC, clamshell Hall lid switch (`PE7` / `SW_LID`), external `PCF8563` RTC (`0x51`), `rtw88_8821cs` SDIO Wi-Fi, 480 MHz suspend OPP |
| **GPU Driver** | Mesa Panfrost | OpenGL ES 3.1 over direct KMS/DRM/GBM (no X11 / no Wayland); unused build-time Clang/OpenCL libraries stripped in `post-build.sh` (~163 MB saved) |
| **Rootfs** | Buildroot `2026.02.3` LTS | BusyBox + glibc + `eudev`, 512 MB `ext4` rootfs + 64 MB `BOOT` (`FAT32`) + 64 MB expandable `ROMS` (`FAT32`) |
| **Memory** | 512 MB LZ4 `zram0` swap | Configured in `S90rg34xx-setup` (`echo lz4 > comp_algorithm`, `536870912` bytes, `swapon /dev/zram0`) |
| **Frontend** | RetroArch `v1.22.2` | Ozone UI (720×480 / 3:2), `udev` input/joypad driver, `glcore` / `gl` KMS context, HTTPS Online Updater (`mbedTLS` + Mozilla CA bundle) |

---

## 2. Custom IndigOS C Utilities (`br2-external/package/rg34xx-launcher/`)

All three utilities are pure C compiled with `-O2 -Wall -Wextra` and zero heavyweight GUI toolkit dependencies:

1. **`rg34xx-launcher` (`rg34xx-launcher.c`)**
   - Full-width 74-column framebuffer console launcher centered on `/dev/tty1` (90-column 720×480 display) with 6 live ANSI palette accent themes (`\033]P5...` / `\033]PD...`) persisted to `/roms/config/theme` and cached to `/etc/indigos-theme`.
   - **Quick-Resume Switcher:** Parses the top 5 valid unique entries from `/roms/playlists/builtin/content_history.lpl` and `/roms/config/last_drastic.txt`.
   - **Minimal Game Browser:** Scans `/roms/<System>/`, supports `* Favorites` (`/roms/config/favorites.txt`), per-game core overrides (`/roms/config/core_overrides.txt`), `L1/R1` page jumps, and `"Browse All Installed Cores..."` for buildbot-downloaded cores.
   - **Save & Config Backup:** Pipes `tar -cf - -C /roms saves states config playlists wifi.txt | gzip` to FAT32-safe `/roms/backups/indigos-backup-YYYYMMDD-HHMMSS.tar.gz` + `sync()`.
   - **Custom RTC + Optional SNTP:** Sets `CLOCK_REALTIME` via `clock_settime()`, writes hardware RTC via `/sbin/hwclock -w -f /dev/rtc1` (external `PCF8563`, when present) and `/dev/rtc0`, saves fallback epoch to `/roms/config/saved_time`, and implements a lightweight 48-byte RFC 4330 UDP SNTP client (`pool.ntp.org` / `time.google.com`, 3s timeout) triggered only on explicit `X` press.
   - **Lid Close Sleep Toggle:** Persists `/roms/config/lid_sleep` (`1` = default ON, `0` = OFF) for clamshell Hall-sensor sleep behavior.
   - **Live RAM Overlay Toggle:** Synchronizes `memory_show` and `menu_enable_widgets` in `/roms/config/retroarch.cfg` so the top-right RAM pill never collides with legacy text OSD notifications (Volume, Brightness, Fast-Forward).

2. **`rg34xx-splash` (`rg34xx-splash.c` + `stb_image.h`)**
   - Zero-dependency `/dev/fb0` 32-bit BGRA splash and live boot progress bar renderer that adapts dynamically to the framebuffer resolution (`720×480`).
   - Supports full image render (`rg34xx-splash <pct> <msg> [img]`) and sub-millisecond flicker-free `--bar-only` updates (`y = 400..480` only).
   - Built-in JPEGs live in `/usr/share/indigos/splashes/` (`pixel.jpg`, `minimal.jpg`, `dystopian.jpg`, `console.jpg`, `prism.jpg`; ~124 KB total). Custom `/roms/config/boot.jpg` or `boot.png` images (`720×480` 3:2 recommended) are aspect-ratio fitted cleanly onto pure black, with automatic fallback to `pixel.jpg`.

3. **`rg34xx-pad` (`rg34xx-pad.c`)**
   - Combines GPIO buttons and dual IIO ADC analog sticks into a single virtual `uinput` gamepad (`Anbernic RG34XXSP Gamepad`, `0x1209:0x3400`).
   - Startup resting center calibration via `EVIOCGABS` clamped to `1750..2350`, deadzone `420`, 50ms hardware axis reconciliation when non-zero, and full axis re-zeroing on wake from `s2idle` sleep.
   - Monitors the clamshell Hall-sensor lid switch (`gpio-keys-lid` / `SW_LID`) to enter `s2idle` on lid close (when `/roms/config/lid_sleep` is enabled) with bounce draining and wake cooldown.
   - Handles ALSA speaker volume (`Vol+/-`), hardware PWM backlight (`Menu + Vol+/-` on `/sys/class/backlight/backlight/brightness`, 0–2499), short-tap `s2idle` sleep/wake, 2.5s safe power-off, and 1.5s `Menu + Select` force-quit.

---

## 3. Boot Sequence & Hardware-Verified Tuning

- **`S05panel`:**
  - Loads `panel-mipi` module after rootfs mount so `request_firmware()` reads `/lib/firmware/panels/anbernic,rg34xx-sp[-v2]-panel.panel` and waits up to 2s for `/dev/fb0` before boot splash rendering.
- **`S90rg34xx-setup`:**
  - Displays graphical boot splash (`15%`) → runs `fsck.fat -a` and mounts `/roms` (preferring TF2 `/dev/mmcblk1p3`, falling back to TF1 `/dev/mmcblk0p3`) → caches `/roms/config/{theme,splash}` onto `/etc/` for pre-`/roms` boot consistency → syncs system clock from external `PCF8563` RTC (`/dev/rtc1`, fallback `/dev/rtc0`) → restores `/roms/config/saved_time` *only* if hardware RTC reports `< 2020` (`40%`).
  - Applies saved CPU Power Profile from `/roms/config/cpu_profile` against the H700 `cpufreq-dt` OPP table (`480, 720, 1008, 1104, 1200, 1320, 1416 MHz` + `1512 MHz` turbo boost):
    - `battery`: `schedutil`, `boost=0`, `scaling_max_freq=1008000`
    - `balanced` *(default)*: `schedutil`, `boost=0`, `scaling_max_freq=1416000`
    - `performance`: `boost=1`, `scaling_max_freq=1512000`, `governor=performance`
  - Activates 512 MB LZ4 `zram0` swap (`65%`) and initializes Allwinner H616 ALSA codec + saved volume/brightness (`80%`).
- **`S92rg34xx-pad`:**
  - Starts `rg34xx-pad` (`90%`), waits for `Anbernic RG34XXSP Gamepad` in `/proc/bus/input/devices`, then runs `udevadm trigger --subsystem-match=input --action=add` and `udevadm settle --timeout=3` to prevent cold-boot `ID_INPUT_JOYSTICK` udev tagging races before `rg34xx-launcher` starts (`100%`).
- **`rg34xx-wifi`:**
  - Keeps `rtw88_8821cs` and `sshd` completely stopped at boot (0 RAM / 0 battery overhead).
  - Parses multiple `SSID` / `Password` pairs from `/roms/wifi.txt` into `/tmp/wpa_supplicant.conf` and persists per-device SSH host keys in `/roms/config/ssh/` (copied onto `/etc/ssh/` with strict `0600` permissions).

---

## 4. Custom RetroArch Patches (`br2-external/board/rg34xx-sp/patches/retroarch/`)

1. **`0001-udev-joypad-sync-on-syn-dropped.patch`:** Resynchronizes all buttons and axes on Linux `EV_SYN / SYN_DROPPED` events so buttons never get stuck after load spikes or wake.
2. **`0002-drm-ctx-release-dropped-gbm-buffer.patch`:** Releases dropped GBM front buffers in `drm_ctx.c` (`gbm_surface_lock_front_buffer` + `gbm_surface_release_buffer`) when `interval == 0` fast-forward drops frames — prevents Mesa 26 Panfrost's 3-buffer swapchain from exhausting and stalling at 0% CPU in `ppoll()`.
3. **`0003-gfx-widgets-handheld-sizing-and-translucency.patch`:** Tunes Ozone widget sizing for small handheld displays (`BASE_FONT_SIZE = 25.0f`, `MSG_QUEUE_FONT_SIZE = 25.0f`, `DEFAULT_BACKDROP = 0.55f`, `msg_queue_bg * 0.72f`) since Ozone does not use XMB's `menu_widget_scale_factor`.

---

## 5. Buildroot External Tree & Core Locking (`post-build.sh`)

- All 18 built-in libretro cores are built from source in `br2-external/package/libretro-*/` and automatically locked via `touch "${core}.lck"` in `post-build.sh`, protecting custom Mali-G31 builds from RetroArch's *"Update Installed Cores"* action (`core_updater_auto_backup = "true"` is also enabled).
- `post-build.sh` builds `/etc/ssl/certs/ca-certificates.crt` from Mozilla CA certs for `mbedTLS` HTTPS downloads and trims unused Mesa build-time Clang/OpenCL artifacts (`libclang*`, `libLLVMSPIRV*`, `clc`).
- `mednafen_pce_fast_libretro.info` maps `pce|zip|chd|cue|ccd|iso|bin` (omitting `.sgx`) with `pce_fast_cdimagecache` disabled by default for 1 GB LPDDR3 RAM safety.

---

## 6. Reproducible Container Build

```bash
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
podman build -t indigos-builder -f Containerfile .

# Choose your DRAM variant (both auto-detect v1 & v2 LCD panels):
./build.sh rg34xxsp_lpddr4_defconfig
# OR:
./build.sh rg34xxsp_lpddr3_defconfig

./build.sh
```

To iterate quickly on the launcher, gamepad daemon, or splash binary without rebuilding the full image:

```bash
./build.sh rg34xx-launcher-rebuild all
```

The final partitioned SD card image is generated at `output/images/sdcard.img` via `genimage-lpddr4.cfg` or `genimage-lpddr3.cfg`.
