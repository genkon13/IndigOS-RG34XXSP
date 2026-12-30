# IndigOS Technical Reference & Architecture Notes (Anbernic RG34XXSP)

This document is the deep-dive companion to [README.md](README.md) and [CHANGELOG.md](CHANGELOG.md) for Linux developers, Buildroot tinkerers, and anyone curious about how IndigOS works under the hood on the **Anbernic RG34XXSP** (Allwinner H700, 2 GB LPDDR4 / 1 GB LPDDR3, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2).

---

## 1. Software Stack & Versions

| Layer | Component | Details |
| :--- | :--- | :--- |
| **TF-A** | ARM Trusted Firmware `v2.12.0` | `sun50i_h616` BL31 |
| **Bootloader** | Mainline U-Boot `2026.01` | Dedicated LPDDR4 1.1 V (`uboot-lpddr4.defconfig`) and LPDDR3 1.2 V (`uboot-lpddr3.defconfig`) builds, automatic v1/v2 LCD panel DTB selection via `PI14`/`PE6` strap (+ `/override.dtb`), TF1 & TF2 boot, AXP717 charge-only boot patch |
| **Kernel** | Mainline Linux `7.3.5` | Open-source H700 patches (ROCKNIX / linux-sunxi): `panel-mipi` generic MIPI-DPI/SPI driver (module loaded via `S05panel`), LCD0 suspend pad release (`PD0`–`PD27`), Mali-G31 GPU OPP, H616 PWM backlight (`PD28`), AXP717 PMIC, clamshell Hall lid switch (`PE7` / `SW_LID`), external `PCF8563` RTC (`0x51`), `rtw88_8821cs` SDIO Wi-Fi, 480 MHz suspend OPP |
| **GPU Driver** | Mesa `26.0.1` Panfrost (LLVM-free) | OpenGL ES 3.1 over direct KMS/DRM/GBM (no X11 / no Wayland). Built with `-Dllvm=disabled` in `external.mk` (only host `mesa_clc`/`panfrost_compile` needed at build time); `post-build.sh` trims unused Clang/OpenCL and target `libLLVM*.so*` (~225 MB saved total, prevents Mono/LLVM symbol collisions in PortMaster PC ports) |
| **Rootfs** | Buildroot `2026.02.3` LTS | BusyBox + glibc + `eudev`, `512M` ext4 (**Lite**) or `640M` ext4 (**PortMaster Edition**) + 64 MB `BOOT` (`FAT32`) + 64 MB expandable `ROMS` (`FAT32`); `/etc/os-release` identifies `IndigOS 2.1 (<Edition>)`, `/etc/fstab` targets `/dev/mmcblk0p2`, rootfs mounts `rw` cleanly |
| **Memory** | 512 MB LZ4 `zram0` swap | Configured in `S90rg34xx-setup` (`echo lz4 > comp_algorithm`, `536870912` bytes, `swapon /dev/zram0`) |
| **Frontend** | RetroArch `v1.22.2` | Ozone UI (720×480 / 3:2) with 6 synced pitch-black IndigOS neon themes (`0004-ozone-indigos-themes.patch`), `udev` input/joypad driver, `glcore` / `gl` KMS context, HTTPS Online Updater (`mbedTLS` + Mozilla CA bundle) |

---

## 2. Custom IndigOS C Utilities (`br2-external/package/rg34xx-launcher/`)

All three utilities are pure C compiled with `-O2 -Wall -Wextra` and zero heavyweight GUI toolkit dependencies:

1. **`rg34xx-launcher` (`rg34xx-launcher.c` + `fb_ui.h` + `stb_truetype.h` + `minigames.h`)**
   - Zero-framework 32-bit `/dev/fb0` graphical UI dynamically sized to the framebuffer (`720×480` on RG34XXSP) with crisp TrueType font rendering (`stb_truetype.h`), 3 live UI text sizes (`Compact` / `Standard` / `Large`), 12h/24h clock, theme-matched Volume & Brightness pop-up sliders, and 6 accent themes synced automatically to RetroArch Ozone (`14..19`).
   - **Quick-Resume & Pick-Up-and-Play:** Parses the top 5 unique entries from `/roms/playlists/builtin/content_history.lpl` and `/roms/config/last_drastic.txt`, with optional **Boot to Last Game** (`/roms/config/boot_last_game`, hold `B` on boot to skip) and **Auto Save & Load State** toggles.
   - **Color-Coded Game Browser & PortMaster:** Scans `/roms/<System>/`, supports `* Favorites` (`/roms/config/favorites.txt`), per-game core overrides (`/roms/config/core_overrides.txt`), **Surprise Me!** random picker (`SELECT`), `L1/R1` page jumps, `"Browse All Installed Cores..."`, and **PortMaster & Ports** (`/roms/ports/*.sh` — automatically hidden on Lite builds when no ports exist).
   - **Hidden IndigOS Games (`minigames.h`):** 5 built-in unlockable framebuffer mini-games with dynamic `g_ui.w` centering for `720×480` screens.
   - **Save & Config Backup:** Pipes `tar -cf - -C /roms saves states config playlists wifi.txt | gzip` to FAT32-safe `/roms/backups/indigos-backup-YYYYMMDD-HHMMSS.tar.gz` + `sync()`.
   - **Custom RTC + Optional SNTP:** Sets `CLOCK_REALTIME` via `clock_settime()`, writes hardware RTC via `/sbin/hwclock -w -f /dev/rtc1` (external `PCF8563`, when present) and `/dev/rtc0`, saves fallback epoch to `/roms/config/saved_time`, and implements a lightweight 48-byte RFC 4330 UDP SNTP client (`pool.ntp.org` / `time.google.com`, 3s timeout) triggered only on explicit `X` press.
   - **Lid Close Sleep Toggle:** Persists `/roms/config/lid_sleep` (`1` = default ON, `0` = OFF) for clamshell Hall-sensor sleep behavior.
   - **Live RAM Overlay Toggle:** Synchronizes `memory_show` and `menu_enable_widgets` in `/roms/config/retroarch.cfg`.

2. **`rg34xx-splash` (`rg34xx-splash.c` + `stb_image.h`)**
   - Zero-dependency `/dev/fb0` 32-bit BGRA splash and live boot progress bar renderer adapting dynamically to `720×480`.
   - Supports full image render (`rg34xx-splash <pct> <msg> [img]`) and sub-millisecond flicker-free `--bar-only` updates (`y = 400..480` only).
   - Built-in JPEGs live in `/usr/share/indigos/splashes/` (`pixel.jpg`, `minimal.jpg`, `dystopian.jpg`, `console.jpg`, `prism.jpg`; ~124 KB total). Custom `/roms/config/boot.jpg` or `boot.png` images (`720×480` 3:2 recommended) are aspect-ratio fitted cleanly onto pure black, with automatic fallback to `pixel.jpg`.

3. **`rg34xx-pad` (`rg34xx-pad.c`)**
   - Combines GPIO buttons and dual IIO ADC analog sticks into a single virtual `uinput` gamepad (`Anbernic RG34XXSP Gamepad`, `0x1209:0x3400`).
   - **v2.1 Dual-Stick Calibration Fix:** Handles both `0..4096` and `-4096..0` ADC ranges properly in `scale_axis()`, startup `EVIOCGABS` resting-center calibration, live poll loop, and 50ms hardware reconciliation, with corrected hardware sign inversions (`ABS_Y` and `ABS_RX` negated; `ABS_X` and `ABS_RY` direct) paired with RG34XXSP's 180°-rotated right-stick DTS so both sticks report standard Linux/SDL2 polarity (`Up = -`, `Down = +`, `Left = -`, `Right = +`).
   - Monitors the clamshell Hall-sensor lid switch (`gpio-keys-lid` / `SW_LID`) to enter `s2idle` on lid close (when `/roms/config/lid_sleep` is enabled) with bounce draining and wake cooldown.
   - Handles ALSA speaker volume (`Vol+/-`), hardware PWM backlight (`Menu + Vol+/-` on `/sys/class/backlight/backlight/brightness`, 0–2499), short-tap `s2idle` sleep/wake, 2.5s safe power-off, and 1.5s `Menu + Select` force-quit.

---

## 3. PortMaster Integration (`br2-external/board/rg34xx-sp/portmaster-hooks/`)

Installed into `/usr/share/indigos-portmaster/` ONLY on PortMaster Edition builds (`rg34xxsp_lpddr4_portmaster_defconfig` / `rg34xxsp_lpddr3_portmaster_defconfig`) and auto-synced onto `/roms/ports/PortMaster/` at boot by `S90rg34xx-setup`:

- **`mod_IndigOS.txt` + `indigos_gamecontrollerdb.txt`:** Configures KMSDRM + ALSA + `SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT=0x1209/0x3400` + `ANALOG_STICKS=2` and overrides `get_controls()` so ports load our ~600-byte RG34XXSP controller mapping (`03002b03091200000034000001000000`, CRC16 `0x032b`, plus legacy zero-CRC fallback) instead of the 250+ KB global `gamecontrollerdb.txt` (prevents Linux's 128 KB `MAX_ARG_STRLEN` / `E2BIG` error on ports like OpenMW that export `SDL_GAMECONTROLLERCONFIG`).
- **`libgl_IndigOS.txt`:** Auto-detects Allwinner H700's dual-card DRM layout (`card0` = `1800000.gpu` Panfrost render-only; `card1` = `platform-display-engine-card` `sun4i-drm`) and sets `LIBGL_FB=0` when `SDL_VIDEODRIVER=kmsdrm` so `gl4es` shares SDL2's GBM context cleanly.
- **`launch_hooks.txt`:** Waits for/terminates `pmsplash` (`love.aarch64`) before `pugwash` opens KMSDRM and redirects `TMPDIR` to `/roms/ports/PortMaster/tmp` on SD storage so large runtime/port downloads never exhaust tmpfs RAM.
- **`Install_PortMaster.sh`:** One-click official downloader fetching `PortMaster.zip` from `PortsMaster/PortMaster-GUI` GitHub releases over Wi-Fi and wiring all IndigOS hooks automatically.

---

## 4. Boot Sequence & Hardware-Verified Tuning

- **`sun50i-h700-anbernic-rg34xx-sp-common.dtsi` (+ 4 variant `.dts` files):**
  - Inherits `sun50i-h700-anbernic-rg35xx-sp.dts` (Hall `PE7` `SW_LID`, external `PCF8563` RTC) and adds mainline `adc-joystick` / `io-channel-mux` / `gpio-mux` (180°-flipped right stick), `BTN_THUMBL`/`BTN_THUMBR`, PWM backlight (`PD28`), corrected `PA2=X` / `PA3=Y` face-button pins, and variant-specific `v1`/`v2` panels + `1.1V` LPDDR4 / `1.2V` LPDDR3 `reg_dcdc3`.
- **`S05panel`:**
  - Loads `panel-mipi` module after rootfs mount so `request_firmware()` reads `/lib/firmware/panels/anbernic,rg34xx-sp[-v2]-panel.panel` and waits up to 2s for `/dev/fb0` before boot splash rendering.
- **`S90rg34xx-setup`:**
  - Displays graphical boot splash (`15%`) → runs `fsck.fat -a` and mounts `/roms` (preferring TF2 `/dev/mmcblk1p3`, falling back to TF1 `/dev/mmcblk0p3`) → caches `/roms/config/{theme,splash}` onto `/etc/` → syncs system clock from external `PCF8563` RTC (`/dev/rtc1`, fallback `/dev/rtc0`) → restores `/roms/config/saved_time` *only* if hardware RTC reports `< 2020` (`40%`) → syncs PortMaster hooks / seeds `Install_PortMaster.sh` (PortMaster Edition only).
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

## 5. Custom RetroArch Patches (`br2-external/board/rg34xx-sp/patches/retroarch/`)

1. **`0001-udev-joypad-sync-on-syn-dropped.patch`:** Resynchronizes all buttons and axes on Linux `EV_SYN / SYN_DROPPED` events so buttons never get stuck after load spikes or wake.
2. **`0002-drm-ctx-release-dropped-gbm-buffer.patch`:** Releases dropped GBM front buffers in `drm_ctx.c` (`gbm_surface_lock_front_buffer` + `gbm_surface_release_buffer`) when `interval == 0` fast-forward drops frames — prevents Mesa 26 Panfrost's 3-buffer swapchain from exhausting and stalling at 0% CPU in `ppoll()`.
3. **`0003-gfx-widgets-handheld-sizing-and-translucency.patch`:** Tunes Ozone widget sizing for small handheld displays (`BASE_FONT_SIZE = 25.0f`, `MSG_QUEUE_FONT_SIZE = 25.0f`, `DEFAULT_BACKDROP = 0.55f`, `msg_queue_bg * 0.72f`) since Ozone does not use XMB's `menu_widget_scale_factor`.
4. **`0004-ozone-indigos-themes.patch`:** Adds 6 pitch-black + pulsing neon glow Ozone themes (`14..19`) synced automatically from IndigOS Settings, backed by custom assets under `/usr/share/retroarch/assets/ozone/png/indigos_*`.

---

## 6. Buildroot External Tree & Core Locking (`post-build.sh`)

- All 18 built-in libretro cores are built from source in `br2-external/package/libretro-*/` and automatically locked via `touch "${core}.lck"` in `post-build.sh`, protecting custom Mali-G31 builds from RetroArch's *"Update Installed Cores"* action (`core_updater_auto_backup = "true"` is also enabled).
- `post-build.sh` generates `/etc/os-release`, creates the `libtinfo.so.6 -> libncurses.so.6` compatibility symlink, installs PortMaster hooks on PortMaster Edition builds only, builds `/etc/ssl/certs/ca-certificates.crt` from Mozilla CA certs for `mbedTLS` HTTPS downloads, trims unused Mesa build-time Clang/OpenCL artifacts, and removes unused target `libLLVM*.so*` / `libSPIRV-Tools*.so*` when `libgallium` is built LLVM-free.
- `mednafen_pce_fast_libretro.info` maps `pce|zip|chd|cue|ccd|iso|bin` (omitting `.sgx`) with `pce_fast_cdimagecache` disabled by default for 1 GB LPDDR3 RAM safety.

---

## 7. Reproducible Container Build

```bash
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
podman build -t indigos-builder -f Containerfile .

# Choose your DRAM variant & edition (all auto-detect v1 & v2 LCD panels):
./build.sh rg34xxsp_lpddr4_defconfig             # 2 GB LPDDR4 (1.1V) — Lite
./build.sh rg34xxsp_lpddr4_portmaster_defconfig  # 2 GB LPDDR4 (1.1V) — PortMaster Edition
./build.sh rg34xxsp_lpddr3_defconfig             # 1 GB LPDDR3 (1.2V) — Lite
./build.sh rg34xxsp_lpddr3_portmaster_defconfig  # 1 GB LPDDR3 (1.2V) — PortMaster Edition

./build.sh
```

To iterate quickly on the launcher, gamepad daemon, or splash binary without rebuilding the full image:

```bash
./build.sh rg34xx-launcher-rebuild all
```

The final partitioned SD card image is generated at `output/images/sdcard.img` via `genimage-lpddr4.cfg` or `genimage-lpddr3.cfg`.
