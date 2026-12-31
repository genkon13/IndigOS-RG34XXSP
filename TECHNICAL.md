# IndigOS Technical Reference & Architecture Notes — Anbernic RG34XXSP (v2.2)

This document is the deep-dive companion to [README.md](README.md) and [CHANGELOG.md](CHANGELOG.md) for Linux developers, Buildroot tinkerers, and anyone curious about how IndigOS works under the hood on the **Anbernic RG34XXSP** (Allwinner H700, 2 GB LPDDR4 / 1 GB LPDDR3, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2).

---

## 1. Software Stack & Versions

| Layer | Component | Details |
| :--- | :--- | :--- |
| **TF-A** | ARM Trusted Firmware `v2.12.0` | `sun50i_h616` BL31 |
| **Bootloader** | Mainline U-Boot `2026.01` | Dedicated LPDDR4 1.1 V (`uboot-lpddr4.defconfig`) and LPDDR3 1.2 V (`uboot-lpddr3.defconfig`) builds, automatic v1/v2 LCD panel DTB selection via `PI14`/`PE6` strap (+ `/override.dtb`), TF1 & TF2 boot, AXP717 charge-only boot patch |
| **Kernel** | Mainline Linux `7.3.5` | Open-source H700 patches (ROCKNIX / linux-sunxi): `panel-mipi` generic MIPI-DPI/SPI driver (module loaded via `S05panel`), LCD0 suspend pad release (`PD0`–`PD27`), `red:status` LED color fix (`PI11`), Mali-G31 GPU OPP, H616 PWM backlight (`PD28`), AXP717 PMIC, clamshell Hall lid switch (`PE7` / `SW_LID`), external `PCF8563` RTC (`0x51`), `rtw88_8821cs` SDIO Wi-Fi, 480 MHz suspend OPP, FAT32/exFAT/SquashFS/FUSE/OverlayFS/loop |
| **GPU Driver** | Mesa `26.0.1` Panfrost (LLVM-free) | OpenGL ES 3.1 over direct KMS/DRM/GBM (no X11 / no Wayland). Built with `-Dllvm=disabled` via `br2-external/external.mk` (only host `mesa_clc`/`panfrost_compile` needed at build time; zero target `libLLVM.so`, saving ~62 MB on top of the ~163 MB Clang/OpenCL trim and preventing Mono/LLVM symbol collisions in PortMaster PC ports) |
| **Rootfs** | Buildroot `2026.02.3` LTS | **Lite (`rg34xxsp_lpddr{4,3}_defconfig`):** 512 MB `ext4`, BusyBox + glibc + `eudev` + `iw 6.17` for on-device Wi-Fi scanning. **PortMaster (`rg34xxsp_lpddr{4,3}_portmaster_defconfig`):** 640 MB `ext4`, adding `bash`, `python3`+`requests`/`certifi`, `SDL2_image`/`mixer`/`ttf`, `OpenAL` (+ tuned `/etc/openal/alsoft.conf`), `libvorbis`, `mpg123`, `speex`, `fontconfig`, `libtinfo.so.6`, `curl`, `rsync`, `squashfs-tools`, `procps-ng`, and `util-linux`. Partitioned with 64 MB `BOOT` (`FAT32`) + 64 MB expandable `ROMS` (`FAT32`); `/etc/os-release` identifies `IndigOS 2.2 (<Edition>)`, `/etc/fstab` targets `/dev/mmcblk0p2`, rootfs mounts `rw` cleanly |
| **Memory** | 512 MB LZ4 `zram0` swap | Configured asynchronously in `S90rg34xx-setup` (`echo lz4 > comp_algorithm`, `536870912` bytes, `swapon /dev/zram0`) |
| **Frontend** | RetroArch `v1.22.2` | Ozone UI (720×480 / 3:2) with 6 synced pitch-black IndigOS neon themes (`14..19`, `0004-ozone-indigos-themes.patch`), `udev` input/joypad driver, `glcore` / `gl` KMS context, HTTPS Online Updater (`mbedTLS` + Mozilla CA bundle), UDP network commands (`127.0.0.1:55355`) for volume/brightness/low-battery OSD toasts |

---

## 2. Custom IndigOS C Utilities (`br2-external/package/rg34xx-launcher/`)

All three utilities are pure C compiled with `-O2 -Wall -Wextra` and zero heavyweight GUI toolkit dependencies (no SDL/GTK/Qt/X11/Wayland in the launcher):

1. **`rg34xx-launcher` (`rg34xx-launcher.c` + `fb_ui.h` + `minigames.h` + `stb_truetype.h` + `stb_image.h`)**
   - **Direct `/dev/fb0` Graphical UI Engine (`fb_ui.h`):** Double-buffered 32-bit BGRA software renderer dynamically sized to the framebuffer (`720×480` on RG34XXSP) with anti-aliased TrueType glyph caching (`stb_truetype.h`), 3 live UI text sizes (`Compact` / `Standard` / `Large`), 12h/24h clock, horizontal marquee scrolling, geometric icons, live Volume/Brightness pop-up OSD, 6 accent themes synced automatically to RetroArch Ozone (`14..19`), and a bright red **`LOW XX%`** top-bar warning pill whenever battery is ≤15% and discharging.
   - **Clean Home & Categorized Settings:** Home Screen puts **`Browse Games`** at Row 0, followed by `Resume Last Game`, `RetroArch`, `DraStic`, `Settings` (with live `Wi-Fi ON` badge), and `Power`. Settings is grouped into **`System`** (`System Info`, `Hardware RAM Test`, `CPU Profile Mode`, `Date & Time`, `Lid Close Sleep`, `Debug Logging`, `Live RAM Overlay`, `Button & Stick Tester`), **`Customization`** (`Accent Theme`, `Text Size`, `Boot Splash`), **`Game Options`** (`Boot to Last Game`, `Auto Save & Load State`, `SD Card Transfer`, `Backup Saves & Configs`), and **`Wi-Fi & SSH/SFTP`**.
   - **Dual-SD (`TF1 + TF2`) Merged Library & Graphical SD Card Transfer:** Automatically detects `/roms2` (FAT32 or exFAT) via `st_dev` comparison against `/`. `scan_system_roms()` and `count_system_roms()` merge `/roms/<SYS>` and `/roms2/<SYS>` alphabetically (including `S_ISREG` filtering + 1-level ROM subfolder scanning) across Browse Games, DraStic, Surprise Me!, and Favorites with green `SD2` badges. Graphical **SD Card Transfer** streams files and recursive subfolders in 256 KB chunks to `.indigos_part` with live progress bars, `fsync()`, exact byte-size verification before unlinking source, and a pure-C **`relink_moved_paths()`** engine (works on both Lite and PortMaster with zero Python dependency) that atomically updates moved paths and `scan_content_dir` across `/roms/playlists/*.lpl`, `/roms/playlists/builtin/*.lpl`, `favorites.txt`, and `last_drastic.txt`.
   - **On-Device Wi-Fi Manager & On-Screen Keyboard:** Invokes `rg34xx-wifi scan` (ephemeral radio scan), presents a theme-matched 3-page on-screen keyboard centered dynamically for `720×480` (`abc`, `ABC`, `123/!@#` with `DEL`, `SPACE`, `DONE`), supports open networks (`__OPEN__`), manual hidden-SSID entry, saved network management, and live-streams `[1/4]` → `[4/4]` connection steps onto the connecting card.
   - **Built-In Hardware RAM Health Test (`run_ram_health_test`):** Allocates up to 512 MB (`MemAvailable - 140 MB` cap) in 16 MB chunks, writes `0xFFFFFFFF`, pauses 120 ms for retention dwell, reads back every 32-bit word, translates faulty pages to physical addresses via `/proc/self/pagemap`, reports `RAM HEALTHY!` or exact faulty range + `xor_mask`, and writes `/roms/ram-health-report.txt` with a suggested `no-map` Device Tree fence.
   - **Hidden IndigOS Games (`minigames.h`):** 5 built-in unlockable framebuffer mini-games with dynamic `g_ui.w` centering for `720×480` screens.
   - **Save & Config Backup:** Pipes `tar -cf - -C /roms saves states config playlists wifi.txt | gzip` to FAT32-safe `/roms/backups/indigos-backup-YYYYMMDD-HHMMSS.tar.gz` and automatically mirrors a copy to `/roms2/backups/` whenever TF2 is mounted.
   - **Custom RTC + Optional SNTP:** Sets `CLOCK_REALTIME` via `clock_settime()`, writes hardware RTC via `/sbin/hwclock -w -f /dev/rtc1` (external `PCF8563`, when present) and `/dev/rtc0`, saves fallback epoch to `/roms/config/saved_time`, and implements a lightweight 48-byte RFC 4330 UDP SNTP client (`pool.ntp.org` / `time.google.com`, 3s timeout) triggered only on explicit `X` press.
   - **Lid Close Sleep Toggle:** Persists `/roms/config/lid_sleep` (`1` = default ON, `0` = OFF) for clamshell Hall-sensor sleep behavior.

2. **`rg34xx-splash` (`rg34xx-splash.c` + `stb_image.h`)**
   - Zero-dependency `/dev/fb0` 32-bit BGRA splash and live boot progress bar renderer adapting dynamically to `720×480` (`--bar-only` updates `y = 400..480` only).
   - Built-in JPEGs live in `/usr/share/indigos/splashes/` (`pixel.jpg`, `minimal.jpg`, `dystopian.jpg`, `console.jpg`, `prism.jpg`; ~124 KB total). Custom `/roms/config/boot.jpg` or `boot.png` images (`720×480` 3:2 recommended) are aspect-ratio fitted cleanly onto pure black, with automatic fallback to `pixel.jpg`.

3. **`rg34xx-pad` (`rg34xx-pad.c`)**
   - Combines GPIO buttons and dual IIO ADC analog sticks into a single virtual `uinput` gamepad (`Anbernic RG34XXSP Gamepad`, `0x1209:0x3400`) with full `0..4096` / `-4096..0` dual-stick calibration, corrected sign inversions (`ABS_Y` and `ABS_RX` negated; `ABS_X` and `ABS_RY` direct paired with RG34XXSP's 180°-rotated right-stick DTS), and 50 ms axis reconciliation.
   - Monitors the clamshell Hall-sensor lid switch (`gpio-keys-lid` / `SW_LID`) to enter `s2idle` on lid close (when `/roms/config/lid_sleep` is enabled) with bounce draining and wake cooldown.
   - Handles ALSA speaker volume (`Vol+/-`), hardware PWM backlight (`Menu + Vol+/-` on `/sys/class/backlight/backlight/brightness`, 0–2499), short-tap `s2idle` sleep/wake, 2.5s safe power-off, and 1.5s `Menu + Select` force-quit.
   - **v2.2 4-Layer Low Battery Watcher:** Polls `/sys/class/power_supply/battery/{capacity,status}` every 5s (zero extra wakeups inside the existing 200 ms `poll()` loop): sends RetroArch UDP `SHOW_MSG` toasts at ≤15%, ≤10%, and repeating ≤5%, blinks hardware LEDs (`green:power` PI12 + `red:status` PI11, with fallback to `green:status`) across all engines, and triggers clean `trigger_clean_poweroff()` (`QUIT` + `sync` + `/sbin/poweroff`) after 2 consecutive readings at ≤3%.

---

## 3. PortMaster Integration (`br2-external/board/rg34xx-sp/portmaster-hooks/`)

Installed into `/usr/share/indigos-portmaster/` ONLY on PortMaster Edition builds (`rg34xxsp_lpddr4_portmaster_defconfig` / `rg34xxsp_lpddr3_portmaster_defconfig`) and auto-synced onto `/roms/ports/PortMaster/` at boot by `S90rg34xx-setup`:

- **`mod_IndigOS.txt` + `indigos_gamecontrollerdb.txt`:** Configures KMSDRM + ALSA + `SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT=0x1209/0x3400` + `ANALOG_STICKS=2` and overrides `get_controls()` so ports load our ~600-byte RG34XXSP controller mapping (`03002b03091200000034000001000000`, CRC16 `0x032b`, plus legacy zero-CRC fallback) instead of the 250+ KB global `gamecontrollerdb.txt` (prevents Linux's 128 KB `MAX_ARG_STRLEN` / `E2BIG` error on ports like OpenMW that export `SDL_GAMECONTROLLERCONFIG`).
- **`libgl_IndigOS.txt`:** Auto-detects Allwinner H700's dual-card DRM layout (`card0` = `1800000.gpu` Panfrost render-only; `card1` = `platform-display-engine-card` `sun4i-drm`) and sets `LIBGL_FB=0` when `SDL_VIDEODRIVER=kmsdrm` so `gl4es` shares SDL2's GBM context cleanly.
- **`launch_hooks.txt`:** Cleans up `pmsplash` (`love.aarch64`) before `pugwash` opens KMSDRM and redirects `TMPDIR` to `/roms/ports/PortMaster/tmp` on SD storage so large runtime/port downloads never exhaust tmpfs RAM.
- **`/etc/openal/alsoft.conf`:** Configures OpenAL Soft (`drivers = alsa`, `frequency = 44100`, `sample-type = int16`, `period_size = 2048`, `periods = 4`, `mmap = false`) to eliminate ALSA buffer-underrun audio crackling in OpenMW, Stardew Valley, and other OpenAL ports.
- **`Install_PortMaster.sh`:** One-click official downloader fetching `PortMaster.zip` from `PortsMaster/PortMaster-GUI` GitHub releases over Wi-Fi and wiring all IndigOS hooks automatically.

---

## 4. ~3-Second Fast Boot, Dual-SD Mount & Hardware Tuning

- **`sun50i-h700-anbernic-rg34xx-sp-common.dtsi` (+ 4 variant `.dts` files):**
  - Inherits `sun50i-h700-anbernic-rg35xx-sp.dts` (Hall `PE7` `SW_LID`, external `PCF8563` RTC) and adds mainline `adc-joystick` / `io-channel-mux` / `gpio-mux` (180°-flipped right stick), `BTN_THUMBL`/`BTN_THUMBR`, PWM backlight (`PD28`), corrected `PA2=X` / `PA3=Y` face-button pins, and variant-specific `v1`/`v2` panels + `1.1V` LPDDR4 / `1.2V` LPDDR3 `reg_dcdc3`.
- **`S05panel`:**
  - Loads `panel-mipi` module after rootfs mount so `request_firmware()` reads `/lib/firmware/panels/anbernic,rg34xx-sp[-v2]-panel.panel` and waits up to 2s for `/dev/fb0` before boot splash rendering.
- **`S90rg34xx-setup`:**
  - **Clean-Shutdown Sentinel (`/etc/indigos-clean`):** Written during clean `stop` (after unmounting `/roms2`, before `/etc/inittab`'s `umount -a -r` cleanly unmounts `/roms`) and seeded at build time in `post-build.sh`.
  - **Smart Mount (`mount_fat_smart()`):** Clean boots skip slow unconditional `fsck.fat -a` scans (mounting 64 GB TF1 + 128 GB TF2 in ~0.05s instead of 30–116s!). Unclean boots (hard Reset / dead battery) automatically show `"Checking & repairing SD cards..."` and run `fsck.fat -a`; any card that fails to mount or mounts read-only also triggers automatic `fsck.fat -a` recovery. Mounts TF1 `/dev/mmcblk0p3` at `/roms` and any optional FAT32/exFAT TF2 partition at `/roms2`.
  - Syncs system clock from external `PCF8563` RTC (`/dev/rtc1`, fallback `/dev/rtc0`), restores `/roms/config/saved_time` *only* if hardware RTC reports `< 2020`, caches `/roms/config/{theme,splash}` onto `/etc/`, syncs PortMaster hooks (PortMaster Edition only), and applies saved CPU Power Profile (`battery` 1.0 GHz, `balanced` 1.42 GHz `schedutil`, `performance` 1.51 GHz turbo).
  - **Background Init:** `zram0` swap, Allwinner H616 ALSA codec unmute + saved volume/brightness, and diagnostic log dumps (`boot.log`, plus full `input.log`/`audio.log` when `/roms/debug` exists) run asynchronously in a background subshell so `rg34xx-launcher` opens immediately (~3 seconds from power-on!).
- **`S92rg34xx-pad`:**
  - Starts `rg34xx-pad`, waits for `Anbernic RG34XXSP Gamepad` in `/proc/bus/input/devices`, and runs `udevadm trigger --subsystem-match=input --action=add` + `udevadm settle --timeout=3` before `rg34xx-launcher` starts.
- **`rg34xx-wifi`:**
  - Keeps `rtw88_8821cs` and `sshd` stopped at boot (0 RAM / 0 battery overhead), uses 0.15s–0.2s `iw dev wlan0 link` polling + fast DHCP (`udhcpc -i wlan0 -n -q -t 6 -T 2`), streams `[1/4]` → `[4/4]` live progress lines, supports ephemeral `scan` that powers the radio right back off if Wi-Fi was off, and persists per-device SSH host keys in `/roms/config/ssh/`.

---

## 5. Custom RetroArch Patches (`br2-external/board/rg34xx-sp/patches/retroarch/`)

1. **`0001-udev-joypad-sync-on-syn-dropped.patch`:** Resynchronizes all buttons and axes on Linux `EV_SYN / SYN_DROPPED` events so buttons never get stuck after load spikes or wake.
2. **`0002-drm-ctx-release-dropped-gbm-buffer.patch`:** Releases dropped GBM front buffers in `drm_ctx.c` (`gbm_surface_lock_front_buffer` + `gbm_surface_release_buffer`) when `interval == 0` fast-forward drops frames — prevents Mesa 26 Panfrost's 3-buffer swapchain from exhausting and stalling at 0% CPU in `ppoll()`.
3. **`0003-gfx-widgets-handheld-sizing-and-translucency.patch`:** Tunes Ozone widget sizing for small handheld displays (`BASE_FONT_SIZE = 25.0f`, `MSG_QUEUE_FONT_SIZE = 25.0f`, `DEFAULT_BACKDROP = 0.55f`, `msg_queue_bg * 0.72f`) since Ozone does not use XMB's `menu_widget_scale_factor`.
4. **`0004-ozone-indigos-themes.patch`:** Adds 6 pitch-black + pulsing neon glow Ozone themes (`14..19`) synced automatically from IndigOS Settings, backed by custom assets under `/usr/share/retroarch/assets/ozone/png/indigos_*`.

---

## 6. Buildroot External Tree & Core Locking (`post-build.sh`)

- All 18 built-in libretro cores are built from source in `br2-external/package/libretro-*/` and automatically locked via `touch "${core}.lck"` in `post-build.sh`, protecting custom Mali-G31 builds from RetroArch's *"Update Installed Cores"* action (`core_updater_auto_backup = "true"` is also enabled).
- `post-build.sh` generates `/etc/os-release` (`IndigOS 2.2`), seeds `/etc/indigos-clean` so first boot is clean, creates the `libtinfo.so.6 -> libncurses.so.6` compatibility symlink, installs PortMaster hooks and tuned `/etc/openal/alsoft.conf` on PortMaster Edition builds only, builds `/etc/ssl/certs/ca-certificates.crt` from Mozilla CA certs for `mbedTLS` HTTPS downloads, trims unused Mesa build-time Clang/OpenCL artifacts, and removes unused target `libLLVM*.so*` / `libSPIRV-Tools*.so*` when `libgallium` is built LLVM-free.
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
