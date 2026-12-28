# IndigOS (v1.2) - Anbernic RG34XXSP

**IndigOS** is a minimal, fast-booting custom Linux OS built from scratch for the **Anbernic RG34XXSP** (Allwinner H700, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2).

Ships as **two ready-to-flash builds** — one for **2 GB LPDDR4 (1.1 V)** units and one for **1 GB LPDDR3 (1.2 V)** revised units — with **automatic v1 / v2 LCD panel detection via the hardware `PE6` strap** in U-Boot (plus manual `/override.dtb` fallback).

Starts with a graphical boot splash and live loading bar, then drops straight into a lightweight custom framebuffer launcher with a built-in **Game Browser**, **Favorites**, **Per-Game Core Picker**, **5-game Quick Resume**, **CPU Power Profiles**, **One-Click Backups**, **Custom RTC + Optional Wi-Fi NTP Sync**, clamshell Hall-sensor lid sleep/wake, live accent themes, clean RetroArch (Ozone UI), **18 pre-tuned libretro cores**, optional Online Core Downloader, and optional standalone DraStic support — no heavy desktop environments, no bloat, and zero background Wi-Fi drain.

> **Linux tinkerer or developer?** See **[TECHNICAL.md](TECHNICAL.md)** for full architecture notes and **[CHANGELOG.md](CHANGELOG.md)** for every RG34XXSP-specific port change.

> [!WARNING]
> **Untested Build & AI-Assisted Port — Test Strictly on Your Own Responsibility:**
> This Anbernic RG34XXSP port was created with AI coding assistance and has **only been build- and compile-tested so far** — it is **not fully tested** and has **not yet been verified on physical RG34XXSP hardware** (across either `LPDDR4`/`LPDDR3` RAM variants or `v1`/`v2` LCD panels). Flashing, booting, or testing these builds is **strictly on your own responsibility**. See **[AI Disclaimer & Testing Status](#ai-disclaimer--testing-status)** and **[Legal Disclaimer & No Warranty](#legal-disclaimer--no-warranty)** below before proceeding.

---

## Which Image Should I Use?

Anbernic shipped two DRAM variants of the RG34XXSP. Each build **automatically detects both v1 and v2 LCD panels** at boot via the `PE6` hardware strap (matching stock Anbernic U-Boot):

| Build / Defconfig | RAM / Voltage | LCD Panel Support | Release Image |
| :--- | :--- | :--- | :--- |
| `rg34xxsp_lpddr4_defconfig` | **2 GB LPDDR4** (1.1 V) — original launch units | Auto-detects **v1** & **v2** (`PE6` strap) | `indigos-rg34xxsp-v1.2-lpddr4.img.gz` |
| `rg34xxsp_lpddr3_defconfig` | **1 GB LPDDR3** (1.2 V) — later revised units (e.g. Metallic Blue / 2026 batches) | Auto-detects **v1** & **v2** (`PE6` strap) | `indigos-rg34xxsp-v1.2-lpddr3.img.gz` |

> **Manual DTB Override (optional):** Both v1 and v2 `.dtb` files are stored in the root of the FAT32 `BOOT` partition, and both `.panel` firmware blobs are included in `/lib/firmware/panels/`. If you ever need to bypass `PE6` auto-detection, copy your desired `.dtb` to `/override.dtb` on the `BOOT` partition — U-Boot automatically prioritizes `/override.dtb` if present.
>
> **Warning:** Never flash an LPDDR3 (1.2 V) image onto an LPDDR4 (1.1 V) unit (or vice versa) — the U-Boot SPL DRAM timings and `vdd-dram` (`DCDC3`) rail voltage are specific to the RAM chip type.

---

## Highlights (IndigOS v1.2)

- **5 Built-In Boot Splashes + Custom Photo + Live Loading Bar:** Displays a theme-matched progress bar (`15%` → `100%`) during boot. Choose from 5 built-in splashes (**Retro Pixel** default, **Minimal Modern**, **Dystopian Glow**, **90s Console Emblem**, **Cosmic Indigo Prism**), preview fullscreen in Settings, or place your own `720×480` 3:2 image at `/roms/config/boot.jpg` (or `boot.png`).
- **Built-In Game Browser, Favorites & Per-Game Core Picker:** Browse `/roms/<System>/` directly from the launcher — press `A` to play, `X` to pick/save a per-game emulator core (including buildbot-downloaded cores), `Y` to toggle `* Favorites`, and `L1 / R1` to jump pages.
- **Quick-Resume Switcher (Last 5 Games):** Press `Left / Right` on the main menu's **Resume** row to cycle through your last 5 played RetroArch/DraStic games.
- **CPU Power Profiles:** Switch live in Settings between **Battery Saver** (1.00 GHz max), **Balanced** (default 1.42 GHz `schedutil`), and **Performance** (1.51 GHz Turbo).
- **One-Click Save & Config Backups:** Archive saves, save states, configs, playlists, and `wifi.txt` into timestamped `.tar.gz` backups under `/roms/backups/`.
- **Custom Date & Time (PCF8563 RTC + Optional Wi-Fi NTP Sync):** Set any date/time directly on the device (persisted to the RG34XXSP's external `PCF8563` RTC + `/roms/config/saved_time`). Wi-Fi never overwrites your custom clock automatically — press `X` anytime to sync via NTP with your chosen UTC offset.
- **Built-In Controls & Custom Splash Guide:** 2-page quick reference right inside **Settings, Themes & System**.
- **RetroArch UI & Cold-Boot Polish:** Tuned Ozone notification widget sizing and translucency (`0003-gfx-widgets-handheld-sizing-and-translucency.patch`) plus cold-boot `udevadm` input settle in `S92rg34xx-pad`.

---

## Core Stack
- **Bootloader:** Mainline U-Boot `2026.01` + ARM Trusted Firmware `v2.12.0`
  - Dedicated LPDDR4 (1.1 V) and LPDDR3 (1.2 V) SPL builds
  - Automatic v1 / v2 panel DTB selection via `PI14` reset pulse + `PE6` pull-up strap (`CONFIG_ANBERNIC_RG34XXSP_DT_SELECTION`) + `/override.dtb` manual override
  - AXP717 charge-only boot support + TF1 (`mmc0`) & TF2 (`mmc2`) support
- **Kernel:** Mainline Linux `7.3.5` + open-source H700 patches
  - All 4 ARM Cortex-A53 cores up to 1.51 GHz (selectable `battery` / `balanced` / `performance` profiles)
  - Generic MIPI-DPI/SPI panel driver (`panel-mipi` module loaded early via `S05panel`) with verified RG34XXSP v1 & v2 720×480 3:2 panel firmware blobs + LCD0 suspend pad release (`PD0`–`PD27` `io_disabled`)
  - Open-source Mesa Panfrost GPU driver (OpenGL ES 3.1, direct KMS/DRM/GBM)
  - Clamshell Hall magnetic lid switch (`PE7` / `SW_LID`, `s2idle` sleep on close + kernel wake on open) and external `PCF8563` RTC (`0x51`)
  - Dual analog sticks (with RG34XXSP 180°-rotated right-stick polarity handled in DTS) + `L3`/`R3`
  - Full AXP717 PMIC support (live battery %, voltage, charging status, clean hardware power-off, power-key wake)
  - Hardware PWM backlight dimming on `PD28` (0–2499 smooth range)
  - Realtek `RTL8821CS` SDIO Wi-Fi module (loaded on demand)
  - 512 MB LZ4 zram swap + automatic FAT32 `fsck` on boot
- **Userspace:** Minimal Buildroot `2026.02.3` LTS (BusyBox + glibc + eudev, 512 MB ext4 rootfs)
- **Launcher, Splash & Daemon:** Custom C framebuffer launcher (`rg34xx-launcher`), zero-dependency `/dev/fb0` boot splash renderer (`rg34xx-splash`), and unified dual-analog gamepad / lid / volume / PWM brightness / sleep & power daemon (`rg34xx-pad`)
- **RetroArch:** `v1.22.2` (720×480 / 3:2 configured) with patched `udev_joypad.c` (`SYN_DROPPED` recovery) + patched `drm_ctx.c` (GBM fast-forward fix) + handheld widget sizing/translucency patch + HTTPS Online Updater (`mbedTLS`)

See [`TECHNICAL.md`](TECHNICAL.md) for the full technical architecture reference and [`CHANGELOG.md`](CHANGELOG.md) for a complete list of every change made for the Anbernic RG34XXSP port.

---

## Included Emulators & Cores (18 Built-In + Standalone DraStic Slot)
- **NES / Famicom:** FCEUmm
- **SNES / SFC:** Snes9x
- **Sega Genesis / SMS / Game Gear / CD:** Genesis Plus GX
- **PC Engine / TurboGrafx-16 / CD:** Beetle PCE FAST *(HuCards need no BIOS; CD games need lowercase `syscard3.pce` in `/roms/system/`)*
- **GB / GBC:** Gambatte, SameBoy
- **GBA:** gpSP (fast-forward ready), mGBA, VBA-M *(720×480 = exact 3× integer scale of GBA 240×160!)*
- **PS1:** SwanStation (Panfrost GLES3), PCSX-ReARMed (NEON, fast-forward ready)
- **N64:** ParaLLEl N64 (Rice), Mupen64Plus-Next
- **NDS:** melonDS, DeSmuME (+ built-in launcher & ROM picker for user-supplied standalone `aarch64` DraStic)
- **Dreamcast:** Flycast (Panfrost GLES3 + ARM64 dynarec)
- **PSP:** PPSSPP (built with FFmpeg for cutscenes + pre-tuned Mali-G31 preset)
- **GameCube (Experimental):** Dolphin libretro core (light/early/2D titles; heavy 3D games exceed the H700 hardware ceiling)

---

## Controls & Hotkeys

| Context | Input | Action |
| :--- | :--- | :--- |
| **Launcher** | D-Pad / Left Stick | Navigate |
| **Launcher** | `A` / `Start` | Launch / Confirm / Preview Boot Splash |
| **Launcher** | `Left` / `Right` | Cycle Last 5 Games, Themes, Splashes, CPU Profile, or Pages |
| **Launcher** | `B` | Back |
| **Game Browser** | `A` / `X` / `Y` | Launch Game / Pick Core / Toggle Favorite (`*`) |
| **Game Browser** | `L1` / `R1` | Jump Page Up / Down |
| **Global** | `Close Lid` / `Open Lid` | Sleep / Wake (`s2idle`, toggleable in **Settings, Themes & System**) |
| **Global** | `Vol+` / `Vol-` | Speaker volume (persisted) |
| **Global** | `Menu + Vol+` / `Vol-` | Hardware PWM brightness (persisted) |
| **Global** | `Power` (quick tap) | Sleep / Wake (`s2idle`) |
| **Global** | `Power` (hold ~2.5s) | Clean Power Off (saves state + safe shutdown) |
| **Global** | `Menu + Select` (1.5s) | Force-quit frozen emulator |
| **RetroArch** | `Menu + X` | Quick Menu |
| **RetroArch** | `Menu + R1` / `L1` | Save State / Load State |
| **RetroArch** | `Menu + R2` | Toggle Fast-Forward |
| **RetroArch** | `Menu + Start` (x2) | Quit RetroArch |

---

## First-Time Setup (Prebuilt Image)
1. **Flash:** Download the image matching your unit's RAM (`indigos-rg34xxsp-v1.2-lpddr4.img.gz` or `indigos-rg34xxsp-v1.2-lpddr3.img.gz`) from GitHub Releases and write it to a microSD card (TF1) using BalenaEtcher, Raspberry Pi Imager, Rufus, or `dd`.
2. **Expand `ROMS` Partition (Important!):** Partition 3 (`ROMS`, FAT32) ships at 64 MB to keep downloads small. Expand partition 3 to fill your SD card before copying games. *(Two-card setup: a FAT32 card in TF2 with partition 3 is automatically preferred if present.)*
3. **First Boot:** Automatically creates `/NES`, `/SNES`, `/Genesis`, `/PCE`, `/Dreamcast`, `/GB`, `/GBC`, `/GBA`, `/NDS`, `/PS1`, `/N64`, `/PSP`, `/GameCube`, `/system`, `/saves`, `/states`, `/playlists`, and `/config` on `ROMS`.
4. **Add Your Own ROMs & BIOS:** Copy legally owned ROMs to their system folders and BIOS files to `/system` (Linux is case-sensitive).
5. **Optional - Custom Boot Splash:** Copy any `720×480` 3:2 image (under ~2 MB; keep the bottom ~80 px simple for the progress bar) to `/roms/config/boot.jpg` (or `boot.png`), select **Custom** under **Settings → Boot Splash**, and press `A` to preview.
6. **Optional - Online Core Downloader:** Toggle Wi-Fi ON in the launcher, open **RetroArch -> Online Updater -> Update Core Info Files**, then open **Core Downloader**. *(All 18 built-in IndigOS cores are locked via `.lck` so they cannot be overwritten.)*
7. **Optional - Standalone DraStic:** Drop your own `aarch64` DraStic files into `/roms/drastic/` (so `/roms/drastic/drastic` exists).
8. **Optional - Multi-Network Wi-Fi & SSH/SFTP:** Edit `wifi.txt` in the root of `ROMS` with one or more `SSID` + `Password` pairs, then toggle **Wi-Fi & SSH/SFTP** in the launcher. Default root password: `rg34xx` (change anytime via `passwd`).
9. **Battery & Charging Tip:** Recharge with a standard **5V/2A** charger (avoid USB-C PD fast chargers).

---

## Building From Source
Builds reproducibly inside a container using Podman (or Docker) and Buildroot `2026.02.3`:

```bash
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
podman build -t indigos-builder -f Containerfile .

# Pick the build matching your RG34XXSP RAM type (both auto-detect v1 & v2 LCD panels):
./build.sh rg34xxsp_lpddr4_defconfig    # 2 GB LPDDR4 (1.1V)
# OR:
./build.sh rg34xxsp_lpddr3_defconfig    # 1 GB LPDDR3 (1.2V)

./build.sh
```

Output image is generated at `output/images/sdcard.img`.

> **Switching between LPDDR4 and LPDDR3 in the same `output/` directory:** Because U-Boot patches and defconfig differ between LPDDR4 and LPDDR3, run `./build.sh uboot-dirclean && ./build.sh` after changing defconfig.

---

## AI Disclaimer & Testing Status

### What Was Done With AI Assistance
- **Upstream IndigOS ([drugarius/IndigOS](https://github.com/drugarius/IndigOS)):** Originally created as an AI-assisted learning project for the Anbernic RG35XX Pro (wiring up Buildroot packages, custom C tools, device tuning, and bug fixes).
- **Anbernic RG34XXSP Port (this repository):** Ported from upstream IndigOS and adapted for the RG34XXSP with AI coding assistance, specifically:
  - **Bootloader & DRAM Variant Support:** Split U-Boot `2026.01` configurations for `LPDDR4` (1.1 V) and `LPDDR3` (1.2 V), split `DCDC3` voltage patches, and U-Boot `PI14` + `PE6` automatic `v1`/`v2` LCD panel DTB selection with `/override.dtb` fallback.
  - **Linux Kernel & Device Trees:** Integrating the upstream/ROCKNIX `panel-mipi-dpi-spi` driver patch (context-refreshed for Linux `7.3.5`), LCD0 suspend pad release and status LED patches, early `S05panel` module loading, and the shared RG34XXSP `.dtsi` plus 4 RAM/panel `.dts` files (clamshell Hall `PE7` lid switch, external `PCF8563` RTC, and 180° right-stick axis flip).
  - **Userspace & Upstream v1.2 Sync:** Porting `rg34xx-launcher`, `rg34xx-pad` (clamshell Hall-sensor lid sleep/wake + Settings toggle), `rg34xx-splash`, init scripts, `720×480` 3:2 RetroArch settings, and merging/adapting upstream IndigOS v1.2 features.
  - **Build System & Documentation:** Buildroot defconfigs (`rg34xxsp_lpddr4_defconfig`, `rg34xxsp_lpddr3_defconfig`), `genimage` configs, `README.md`, `TECHNICAL.md`, `CHANGELOG.md`, and release notes.

### Testing Status & Own Responsibility Warning
> [!CAUTION]
> **Not Fully Tested — Test Only on Your Own Responsibility:**
> This RG34XXSP port has **only been build- and compile-tested so far** and has **not yet been verified on physical Anbernic RG34XXSP hardware** (including `LPDDR4`/`LPDDR3` DRAM initialization, `v1`/`v2` LCD panel auto-detection, clamshell sleep/wake, charging/PMIC behavior, Wi-Fi, audio, and emulators). Because AI-assisted low-level bootloader, voltage regulator (`DCDC3`), kernel, and device-tree changes can cause boot failures, display/input issues, or hardware/SD card risks, **flashing and testing this build is strictly on your own responsibility**. Always verify your device's RAM variant and back up your SD card and saves before testing.

## Credits
Built on the shoulders of the open-source Linux handheld community — huge thanks to **drugarius (upstream IndigOS)**, **ROCKNIX**, **Mainline Linux**, **U-Boot**, **ARM Trusted Firmware**, **Buildroot**, **Mesa Panfrost**, **stb_image**, and **RetroArch / libretro** contributors.

## Legal Disclaimer & No Warranty
This software, build tree, and any release images are provided **"AS IS"**, without warranty of any kind, express or implied. By downloading, building, flashing, or running this OS (including optional custom boot splash images or extra downloaded cores), you accept full responsibility for any risk, including bricked hardware, charging/battery issues, SD card corruption, or data/save loss. Always back up your SD card and saves first.

No game ROMs, console BIOS/firmware files, proprietary stock OS files, or closed-source binaries are included. Piracy is not supported; users are solely responsible for supplying legally owned software. Not affiliated with or endorsed by Anbernic, Allwinner, Nintendo, Sony, or any other trademark holder.
