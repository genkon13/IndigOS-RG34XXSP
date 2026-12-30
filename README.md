<div align="center">

# IndigOS v2.1 — Anbernic RG34XXSP 🎮✨

**Fast, lightweight, and built from scratch to just play games — now in Lite & PortMaster Editions for LPDDR4 & LPDDR3 units with automatic v1/v2 panel detection.**

[![Device](https://img.shields.io/badge/Device-RG34XXSP-8B5CF6?style=for-the-badge&labelColor=4B0082)](#)
[![Version](https://img.shields.io/badge/Release-v2.1-8B5CF6?style=for-the-badge&labelColor=4B0082)](../../releases)
[![RAM](https://img.shields.io/badge/RAM-LPDDR4%20%7C%20LPDDR3-8B5CF6?style=for-the-badge&labelColor=4B0082)](#which-image-should-i-use)
[![Panels](https://img.shields.io/badge/Panels-Auto%20v1%20%2F%20v2-8B5CF6?style=for-the-badge&labelColor=4B0082)](#which-image-should-i-use)
[![Cores](https://img.shields.io/badge/Built--In%20Cores-18-8B5CF6?style=for-the-badge&labelColor=4B0082)](#included-systems)

[Which Image?](#which-image-should-i-use) · [What's New](#whats-new-in-v20--v21) · [Screenshots](#screenshots) · [Systems](#included-systems) · [Controls](#controls--hotkeys) · [Quick Start](#quick-start-setup) · [Technical Docs](TECHNICAL.md) · [Changelog](CHANGELOG.md)

</div>

---

Welcome to **IndigOS v2.1** for the **Anbernic RG34XXSP** (Allwinner H700, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2). It boots directly into a clean custom `/dev/fb0` graphical launcher and RetroArch (Ozone UI) with clamshell Hall-sensor lid sleep/wake, **18 locked libretro cores**, optional standalone DraStic support, and optional native `aarch64` **PortMaster** support — no heavy frontends, no bloat, and zero background Wi-Fi drain.

> **Linux tinkerer or developer?** See **[TECHNICAL.md](TECHNICAL.md)** for full architecture notes and **[CHANGELOG.md](CHANGELOG.md)** for every RG34XXSP-specific port change.

> [!WARNING]
> **Untested Build & AI-Assisted Port — Test Strictly on Your Own Responsibility:**
> This Anbernic RG34XXSP port was created with AI coding assistance and has **only been build- and compile-tested so far** — it is **not fully tested** and has **not yet been verified on physical RG34XXSP hardware** (across either `LPDDR4`/`LPDDR3` RAM variants, `v1`/`v2` LCD panels, or Lite/PortMaster editions). Flashing, booting, or testing these builds is **strictly on your own responsibility**. See **[AI Disclaimer & Testing Status](#ai-disclaimer--testing-status)** and **[Legal Disclaimer & No Warranty](#legal-disclaimer--no-warranty)** below before proceeding.

---

## Which Image Should I Use?

Anbernic shipped two DRAM variants of the RG34XXSP, and IndigOS v2.1 offers both **Lite** (pure retro emulation) and **PortMaster** (adds native `aarch64` PC/indie ports). Every build **automatically detects both v1 and v2 720×480 LCD panels** at boot via the hardware `PE6` strap (matching stock Anbernic U-Boot):

| Build / Defconfig | RAM / Voltage | Edition | LCD Panel Support |
| :--- | :--- | :--- | :--- |
| `rg34xxsp_lpddr4_defconfig` | **2 GB LPDDR4** (1.1 V) — original launch units | **Lite** *(512 MB rootfs)* | Auto-detects **v1** & **v2** (`PE6` strap) |
| `rg34xxsp_lpddr4_portmaster_defconfig` | **2 GB LPDDR4** (1.1 V) — original launch units | **PortMaster** *(640 MB rootfs)* | Auto-detects **v1** & **v2** (`PE6` strap) |
| `rg34xxsp_lpddr3_defconfig` | **1 GB LPDDR3** (1.2 V) — later revised units (e.g. Metallic Blue / 2026 batches) | **Lite** *(512 MB rootfs)* | Auto-detects **v1** & **v2** (`PE6` strap) |
| `rg34xxsp_lpddr3_portmaster_defconfig` | **1 GB LPDDR3** (1.2 V) — later revised units (e.g. Metallic Blue / 2026 batches) | **PortMaster** *(640 MB rootfs)* | Auto-detects **v1** & **v2** (`PE6` strap) |

> **Manual DTB Override (optional):** Both v1 and v2 `.dtb` files are stored in the root of the FAT32 `BOOT` partition, and both `.panel` firmware blobs are included in `/lib/firmware/panels/`. If you ever need to bypass `PE6` auto-detection, copy your desired `.dtb` to `/override.dtb` on the `BOOT` partition — U-Boot automatically prioritizes `/override.dtb` if present.
>
> **Warning:** Never flash an LPDDR3 (1.2 V) image onto an LPDDR4 (1.1 V) unit (or vice versa) — the U-Boot SPL DRAM timings and `vdd-dram` (`DCDC3`) rail voltage are specific to the RAM chip type.

---

## What's New in v2.0 & v2.1

- **Dual-Edition Support (Lite + PortMaster Edition)**
  - **PortMaster Edition** (`*_portmaster_defconfig`) adds the full native `aarch64` PortMaster runtime (`bash`, `python3`, `SDL2_image`/`mixer`/`ttf`, `OpenAL`, `speex`, `fontconfig`, `squashfs`, `curl`, `rsync`, `util-linux`) plus RG34XXSP-adapted IndigOS KMSDRM, GL4ES dual-card, and controller hooks (`0x1209/0x3400`, `Anbernic RG34XXSP Gamepad`).
  - Includes a built-in **1-click official PortMaster installer** right inside `Browse Games -> PortMaster & Ports` (turn Wi-Fi on, press `A`, and it fetches the latest official PortMaster release directly from GitHub).
  - **IndigOS Lite** stays 100% pure — `PortMaster & Ports` automatically stays hidden when no port scripts are present.
- **Full Graphical `/dev/fb0` UI (`fb_ui.h` + `stb_truetype.h`)**
  - Replaced the console text UI with a zero-framework 32-bit graphical interface dynamically sized to the RG34XXSP's **720×480** display across Home, Browse Games, Settings (including **Lid Close Sleep**), System Info, Date & Time, Backups, Controls Guide, Wi-Fi Manager, Input Tester, and Power Options.
  - **6 synced neon themes** (Indigo, Crimson, Emerald, Amber Gold, Ocean Blue, Monochrome) that update both the launcher and RetroArch's pitch-black Ozone theme (`0004-ozone-indigos-themes.patch`) together.
  - **Live Text Size** (`Compact` / `Standard` / `Large`), **12h/24h Clock** (`Y` in Date & Time), **Boot to Last Game** (hold `B` on boot to skip), **Auto Save & Load State**, **Surprise Me!** (`SELECT` in Game Browser), and theme-matched Volume & Brightness pop-up sliders.
- **Right Analog Stick & Face Button (`X`/`Y`) Hardware Fixes**
  - Fixed `rg34xx-pad` to handle both `0..4096` and `-4096..0` ADC axis ranges and corrected right-stick sign inversions (`ABS_Y` and `ABS_RX` negated; `ABS_X` and `ABS_RY` direct) alongside RG34XXSP's 180°-rotated right-stick DTS.
  - Fixed the upstream `rg35xx-2024.dts` `PA2`/`PA3` swap in `sun50i-h700-anbernic-rg34xx-sp-common.dtsi` so physical `X` (North) = `PA2` and `Y` (West) = `PA3`.
- **~62 MB Smaller Images (LLVM-Free Mesa Panfrost)**
  - Rebuilt Mesa `26.0.1` Panfrost with `-Dllvm=disabled` in `external.mk` and stripped unused target `libLLVM*.so*` / `libSPIRV-Tools*.so*` in `post-build.sh` — saves ~62 MB across all builds and prevents Mono/LLVM symbol collisions in PC ports.
- **Clean System Identity & Mount Polish**
  - `/etc/os-release` identifies cleanly as `IndigOS 2.1 <Edition> (Anbernic RG34XXSP)`, `/etc/fstab` targets `/dev/mmcblk0p2`, and `extlinux.conf` / `boot.cmd` mount rootfs `rw` cleanly out of the box.

> [!IMPORTANT]
> **Psst... hidden Easter eggs!** 👀  
> There are **5 original secret games** tucked away inside IndigOS (centered dynamically for the 720×480 screen). Open `Browse Games -> IndigOS Games` to read the riddles and start the scavenger hunt. Stuck on one? Clicking a locked riddle lets you ask for an easier hint.

---

## Screenshots

*(Upstream IndigOS v2 UI preview — rendered dynamically at 720×480 on RG34XXSP)*

| Boot Splash & Loading Bar | IndigOS Home Launcher |
| :---: | :---: |
| ![IndigOS Boot Splash](screenshots/01-v2-boot-splash.png) | ![IndigOS Home Launcher](screenshots/02-v2-home.png) |

| Browse Games & Color Console Tags | Settings, Themes & Quick-Resume |
| :---: | :---: |
| ![IndigOS Game Browser](screenshots/03-v2-browse.png) | ![IndigOS Settings](screenshots/04-v2-settings.png) |

| First-Boot Welcome Card | Built-In Controls & Hotkeys Guide |
| :---: | :---: |
| ![IndigOS Welcome Card](screenshots/05-v2-welcome.png) | ![IndigOS Controls Guide](screenshots/06-v2-guide.png) |

---

## Included Systems

| System | Built-In Emulator(s) | Notes |
| :--- | :--- | :--- |
| **Game Boy Advance** | gpSP, mGBA, VBA-M | 720×480 = exact 3× integer scale of GBA 240×160; gpSP fast-forward ready |
| **Game Boy / Color** | Gambatte, SameBoy | Ready out of the box |
| **Nintendo DS** | melonDS, DeSmuME | Plus a menu slot for your own `aarch64` standalone DraStic |
| **PlayStation 1** | SwanStation, PCSX-ReARMed | Sharp 3D (Panfrost GLES3) or fast NEON mode |
| **Nintendo 64** | ParaLLEl N64, Mupen64Plus-Next | Pre-tuned Mali-G31 presets |
| **NES & SNES** | FCEUmm, Snes9x | Ready out of the box |
| **Sega Genesis / GG / CD** | Genesis Plus GX | Covers Master System, Genesis, Game Gear, and Sega CD |
| **PC Engine / TG-16 / CD** | Beetle PCE FAST | CD games need lowercase `syscard3.pce` in `/roms/system/` |
| **Dreamcast & PSP** | Flycast, PPSSPP | Tuned presets included (FFmpeg cutscenes built into PPSSPP) |
| **GameCube** | Dolphin (Experimental) | Best for light/2D games; heavy 3D pushes past this hardware |
| **PortMaster & Ports** | Official PortMaster *(PortMaster Edition)* | Native `aarch64` ports (Stardew Valley, Morrowind/OpenMW, indie PC ports) |

> [!NOTE]
> **Want more classic systems?** All 18 built-in cores are locked via `.lck` so RetroArch updates won't overwrite them. You can turn Wi-Fi on and grab extra 2D cores (Atari, Arcade, WonderSwan, Neo Geo Pocket, etc.) in RetroArch's `Online Updater -> Core Downloader` — just skip untested 3D cores since they can crash on this chip.

---

## Controls & Hotkeys

| Where | Buttons | Action |
| :--- | :--- | :--- |
| **Menus** | D-Pad / Left Stick · `A` · `B` | Move · Open / Preview · Back |
| **Menus** | `Left` / `Right` | Flip Last 5 Games, Themes, Splashes, Settings, or Pages |
| **Game Browser** | `A` · `X` · `Y` · `SELECT` | Play · Pick Core · Favorite (`*`) · Surprise Me! |
| **Game Browser** | `L1` / `R1` | Jump Page Up / Down |
| **Anywhere** | `Close Lid` / `Open Lid` | Clamshell Sleep / Wake (`s2idle`, toggleable in **Settings & System**) |
| **Anywhere** | `Vol +/-` · `Menu + Vol +/-` | Speaker Volume · Hardware PWM Brightness (saved automatically) |
| **Anywhere** | `Power` tap · `Power` hold 2.5s | Sleep / Wake · Safe Power Off (saves state + clean shutdown) |
| **Anywhere** | `Menu + Select` (hold 1.5s) | Force-Quit a Frozen Game |
| **In-Game** | `Menu + X` · `Menu + Start` (x2) | RetroArch Quick Menu · Quit to IndigOS |
| **In-Game** | `Menu + R1` · `Menu + L1` · `Menu + R2` | Save State · Load State · Fast-Forward |

---

## Quick Start Setup

1. **Download & Flash** — Grab the image matching your RG34XXSP's RAM (`lpddr4` or `lpddr3`) and preferred edition (`lite` or `portmaster`) from [Releases](../../releases) and write it to a microSD card (TF1) using BalenaEtcher, Raspberry Pi Imager, Rufus, or `dd`.
2. **Expand `ROMS`** — To keep downloads small, partition 3 (`ROMS`, FAT32) starts at 64 MB. Expand it with your preferred partitioning tool (GParted/Disks on Linux, DiskGenius/MiniTool on Windows, or Disk Utility on Mac). Using a second FAT32 SD card in TF2 with partition 3? IndigOS picks it up automatically.
3. **Boot Once & Add Games** — Power on once so IndigOS creates all your folders (`/NES`, `/SNES`, `/Genesis`, `/PCE`, `/Dreamcast`, `/GB`, `/GBC`, `/GBA`, `/NDS`, `/PS1`, `/N64`, `/PSP`, `/GameCube`, `/system`, `/saves`, `/states`, `/playlists`, `/config`), then copy your legally owned ROMs and any needed BIOS files into `/system` (Linux is case-sensitive).
4. **Optional — Setting up PortMaster *(PortMaster Edition)*** — Add your Wi-Fi to `/roms/wifi.txt`, toggle Wi-Fi ON from Home, open `Browse Games -> PortMaster & Ports`, and select **`Install_PortMaster`**! It downloads the official PortMaster release and wires up all RG34XXSP controller/Panfrost hooks automatically.

> [!TIP]
> **Charging Tip:** Use a standard **5V/2A** charger and avoid high-wattage USB-C PD fast chargers.

<details>
<summary><b>Built-In Extras (Custom Boot Splash, Wi-Fi / SSH, Backups, Custom PCF8563 Clock, DraStic)</b></summary>

- **Custom Boot Splash**
  - Rename any photo (`720×480` 3:2 looks sharpest, keep under ~2 MB) to lowercase `boot.jpg` or `boot.png` and place it in `/roms/config/`.
  - Pick Custom in `Settings -> Boot Splash` and press `A` to preview. Keep the bottom ~80 px simple so the loading bar stays easy to read (missing or invalid files safely fall back to stock).
- **Wi-Fi & Wireless Transfers (SSH / SFTP)**
  - Put one or more `SSID` + `Password` pairs in `wifi.txt` on `ROMS`, then toggle **Wi-Fi & SSH/SFTP** ON from Home.
  - Connect to `root@<IP>` (default password: `rg34xx`, change anytime via `passwd`) to drop games straight into `/roms/`. Wi-Fi stays off whenever you aren't using it.
- **One-Click Backups**
  - Back up your saves, save states, favorites, and configs into timestamped `.tar.gz` archives under `/roms/backups/` anytime from Settings before upgrading or swapping cards.
- **Custom Clock (External PCF8563 RTC + Optional Wi-Fi NTP Sync)**
  - Set any date/time in `Settings -> Date & Time` (press `Y` for 12h/24h); persisted to the RG34XXSP's external `PCF8563` RTC (`/dev/rtc1`), SoC RTC (`/dev/rtc0`), and `/roms/config/saved_time`. Turning Wi-Fi on never overwrites your clock unless you explicitly press `X` to sync internet time.
- **Optional Standalone DraStic (NDS)**
  - Copy your own `aarch64` DraStic files into `/roms/drastic/` (so `/roms/drastic/drastic` exists). Left Stick moves the stylus, `L3` taps, `L2` swaps screens, `R2` fast-forwards.

</details>

---

## Building From Source

Builds reproducibly inside a container using Podman (or Docker) and Buildroot `2026.02.3`:

```bash
git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git
podman build -t indigos-builder -f Containerfile .

# Pick the build matching your RG34XXSP RAM type & edition (all auto-detect v1 & v2 LCD panels):
./build.sh rg34xxsp_lpddr4_defconfig             # 2 GB LPDDR4 (1.1V) — Lite
./build.sh rg34xxsp_lpddr4_portmaster_defconfig  # 2 GB LPDDR4 (1.1V) — PortMaster Edition
./build.sh rg34xxsp_lpddr3_defconfig             # 1 GB LPDDR3 (1.2V) — Lite
./build.sh rg34xxsp_lpddr3_portmaster_defconfig  # 1 GB LPDDR3 (1.2V) — PortMaster Edition

./build.sh
```

Output image is generated at `output/images/sdcard.img`.

> **Switching between LPDDR4 and LPDDR3 in the same `output/` directory:** Because U-Boot patches and defconfig differ between LPDDR4 and LPDDR3, run `./build.sh uboot-dirclean && ./build.sh` after changing defconfig.

See **[TECHNICAL.md](TECHNICAL.md)** for the full kernel, GPU, Device Tree, PortMaster hooks, patch, and Buildroot reference.

---

## AI Disclaimer & Testing Status

### What Was Done With AI Assistance
- **Upstream IndigOS ([drugarius/IndigOS](https://github.com/drugarius/IndigOS)):** Originally created as an AI-assisted learning project for the Anbernic RG35XX Pro (wiring up Buildroot packages, custom C tools, graphical UI, PortMaster hooks, device tuning, and bug fixes).
- **Anbernic RG34XXSP Port (this repository):** Ported from upstream IndigOS and adapted for the RG34XXSP with AI coding assistance, specifically:
  - **Bootloader & DRAM Variant Support:** Split U-Boot `2026.01` configurations for `LPDDR4` (1.1 V) and `LPDDR3` (1.2 V), split `DCDC3` voltage patches, and U-Boot `PI14` + `PE6` automatic `v1`/`v2` LCD panel DTB selection with `/override.dtb` fallback.
  - **Linux Kernel & Device Trees:** Integrating the upstream/ROCKNIX `panel-mipi-dpi-spi` driver patch (context-refreshed for Linux `7.3.5`), LCD0 suspend pad release and status LED patches, early `S05panel` module loading, and the shared RG34XXSP `.dtsi` plus 4 RAM/panel `.dts` files (clamshell Hall `PE7` lid switch, external `PCF8563` RTC, 180° right-stick axis flip, and `PA2`/`PA3` `X`/`Y` hardware fix).
  - **Userspace & Upstream v2.0 / v2.1 Sync:** Porting the graphical `rg34xx-launcher` (`fb_ui.h`, `stb_truetype.h`, `minigames.h` centered for `720×480`), `rg34xx-pad` (clamshell Hall-sensor lid sleep/wake + Settings toggle + dual-stick calibration fix), `rg34xx-splash`, synced Ozone neon themes (`0004-ozone-indigos-themes.patch`), LLVM-free Mesa Panfrost, and RG34XXSP PortMaster hooks (`0x1209/0x3400`).
  - **Build System & Documentation:** Buildroot defconfigs (`rg34xxsp_lpddr4_defconfig`, `rg34xxsp_lpddr4_portmaster_defconfig`, `rg34xxsp_lpddr3_defconfig`, `rg34xxsp_lpddr3_portmaster_defconfig`), `genimage` configs, `README.md`, `TECHNICAL.md`, and `CHANGELOG.md`.

### Testing Status & Own Responsibility Warning
> [!CAUTION]
> **Not Fully Tested — Test Only on Your Own Responsibility:**
> This RG34XXSP port has **only been build- and compile-tested so far** and has **not yet been verified on physical Anbernic RG34XXSP hardware** (including `LPDDR4`/`LPDDR3` DRAM initialization, `v1`/`v2` LCD panel auto-detection, clamshell sleep/wake, analog stick polarity, PortMaster, charging/PMIC behavior, Wi-Fi, audio, and emulators). Because AI-assisted low-level bootloader, voltage regulator (`DCDC3`), kernel, and device-tree changes can cause boot failures, display/input issues, or hardware/SD card risks, **flashing and testing this build is strictly on your own responsibility**. Always verify your device's RAM variant and back up your SD card and saves before testing.

## Credits
Built on the shoulders of the open-source Linux handheld community — huge thanks to **drugarius (upstream IndigOS)**, **ROCKNIX**, **PortMaster**, **Mainline Linux**, **U-Boot**, **ARM Trusted Firmware**, **Buildroot**, **Mesa Panfrost**, **stb_image & stb_truetype**, and **RetroArch / libretro** contributors.

## Legal Disclaimer & No Warranty
This software, build tree, and any release images are provided **"AS IS"**, without warranty of any kind, express or implied. By downloading, building, flashing, or running this OS (including optional custom boot splash images, PortMaster ports, or extra downloaded cores), you accept full responsibility for any risk, including bricked hardware, charging/battery issues, SD card corruption, or data/save loss. Always back up your SD card and saves first.

No game ROMs, console BIOS/firmware files, commercial PC game files, proprietary stock OS files, or closed-source binaries are included. Piracy is not supported; users are solely responsible for supplying legally owned software. Not affiliated with or endorsed by Anbernic, Allwinner, Nintendo, Sony, or any other trademark holder.
