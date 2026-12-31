<div align="center">

# IndigOS v2.2 — Anbernic RG34XXSP 🎮✨

**~3-second boots, dual microSD support, on-device Wi-Fi, and built from scratch to just play games — in Lite & PortMaster Editions for LPDDR4 & LPDDR3 units with automatic v1/v2 panel detection.**

[![Device](https://img.shields.io/badge/Device-RG34XXSP-8B5CF6?style=for-the-badge&labelColor=4B0082)](#)
[![Version](https://img.shields.io/badge/Release-v2.2-8B5CF6?style=for-the-badge&labelColor=4B0082)](../../releases)
[![Boot](https://img.shields.io/badge/Boot%20Time-~3%20sec-8B5CF6?style=for-the-badge&labelColor=4B0082)](#whats-new-in-v22)
[![RAM](https://img.shields.io/badge/RAM-LPDDR4%20%7C%20LPDDR3-8B5CF6?style=for-the-badge&labelColor=4B0082)](#which-image-should-i-use)
[![Panels](https://img.shields.io/badge/Panels-Auto%20v1%20%2F%20v2-8B5CF6?style=for-the-badge&labelColor=4B0082)](#which-image-should-i-use)
[![Cores](https://img.shields.io/badge/Built--In%20Cores-18-8B5CF6?style=for-the-badge&labelColor=4B0082)](#included-systems)

[Which Image?](#which-image-should-i-use) · [What's New](#whats-new-in-v22) · [Screenshots](#screenshots) · [Systems](#included-systems) · [Controls](#controls--hotkeys) · [Quick Start](#quick-start-setup) · [Technical Docs](TECHNICAL.md) · [Changelog](CHANGELOG.md)

</div>

---

Welcome to **IndigOS v2.2** for the **Anbernic RG34XXSP** (Allwinner H700, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2). It boots in ~3 seconds straight into a clean custom `/dev/fb0` graphical launcher and RetroArch (Ozone UI) with clamshell Hall-sensor lid sleep/wake, **18 locked libretro cores**, dual-SD (`TF1 + TF2`) support, on-device Wi-Fi, optional standalone DraStic support, and optional native `aarch64` **PortMaster** support — no heavy frontends, no bloat, and zero background Wi-Fi drain.

> **Linux tinkerer or developer?** See **[TECHNICAL.md](TECHNICAL.md)** for full architecture notes and **[CHANGELOG.md](CHANGELOG.md)** for every RG34XXSP-specific port change.

> [!WARNING]
> **Untested Build & AI-Assisted Port — Test Strictly on Your Own Responsibility:**
> This Anbernic RG34XXSP port was created with AI coding assistance and has **only been build- and compile-tested so far** — it is **not fully tested** and has **not yet been verified on physical RG34XXSP hardware** (across either `LPDDR4`/`LPDDR3` RAM variants, `v1`/`v2` LCD panels, or Lite/PortMaster editions). Flashing, booting, or testing these builds is **strictly on your own responsibility**. See **[AI Disclaimer & Testing Status](#ai-disclaimer--testing-status)** and **[Legal Disclaimer & No Warranty](#legal-disclaimer--no-warranty)** below before proceeding.

---

## Which Image Should I Use?

Anbernic shipped two DRAM variants of the RG34XXSP, and IndigOS v2.2 offers both **Lite** (pure retro emulation) and **PortMaster** (adds native `aarch64` PC/indie ports). All four builds share the exact same ~3-second boot, dual-SD (`TF1 + TF2`) support, on-device Wi-Fi scanner & keyboard, low-battery alerts, 6 synced themes, 18 locked RetroArch cores, hardware RAM health tester, and **automatic v1 & v2 720×480 LCD panel detection** at boot via the hardware `PE6` strap (matching stock Anbernic U-Boot):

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

## What's New in v2.2

- **~3-Second Fast Boot (Clean-Shutdown Smart Mount)**
  - Clean Power Off / Reboot now leaves a lightweight clean-shutdown marker (`/etc/indigos-clean`) so the next boot skips slow full-disk `fsck.fat` scans (saving 10–30+ seconds on large 64 GB / 128 GB microSD cards!) while `zram0` swap, audio unmute, and logs initialize in the background.
  - Hard resets, dead batteries, or dirty cards pulled from a PC still auto-repair safely with `fsck.fat -a`.
- **Full Dual-SD Card (`TF1 + TF2`) Support & Graphical SD Card Transfer**
  - Plug any FAT32 or exFAT card into **TF2** and IndigOS mounts it automatically at `/roms2` without touching TF1 — keep ROMs on TF1, expand onto TF2, or mix both!
  - **Browse Games**, **DraStic**, **Surprise Me!**, and **Favorites** merge both cards alphabetically with green `SD2` badges (plus 1-level ROM subfolder scanning for ROM hacks and multi-file sets), **System Info** displays side-by-side TF1 & TF2 storage bars, and **Save Backups** auto-mirror onto `/roms2/backups/`.
  - New graphical **`SD Card Transfer (TF1 <-> TF2)`** tool (`Settings -> Game Options`) moves or copies individual games, subfolders (`DIR` badges), whole folders, or saves/states with live progress bars, exact byte-size verification, and **automatic RetroArch playlist, History, and Favorites relinking**!
- **On-Device Wi-Fi Scanner, On-Screen Keyboard & Live Connection Steps**
  - Scan nearby Wi-Fi networks (`iw`), pick one, and enter your password right on the handheld with a theme-matched 3-page on-screen keyboard centered for 720×480 (`DEL`, shift, symbols, open networks, manual hidden-SSID entry) — **radio stays 100% OFF until you want it** (even scanning powers the radio right back off!).
  - Faster connection polling (`0.2s` link checks + faster DHCP) with live `[1/4]` → `[4/4]` step progress streamed right onto the screen.
- **4-Layer Low Battery Notifications & Safe Auto-Save Shutdown**
  - **In-game RetroArch toasts** at **≤15%**, **≤10%**, and repeating **≤5%** (`CRITICAL BATTERY - Plug in NOW!`).
  - **Hardware LED blink** across *every* engine (RetroArch, DraStic, PortMaster, Launcher): slow warning blink at ≤15%, fast urgent blink at ≤5% (`green:power` + RG34XXSP `red:status`), snapping back to solid green the second you plug in a charger.
  - **Launcher red `LOW XX%` pill** in the top bar whenever ≤15% and unplugged.
  - **Safe Auto-Save Shutdown at ≤3%:** Tells RetroArch to save SRAM + auto-savestate, flushes `sync`, and powers off cleanly before the battery can hard-cut and corrupt saves or SD cards.
- **Built-In Hardware RAM Health Test (`Settings -> System -> Hardware RAM Test`)**
  - A 1-click ~4-second physical RAM bit-flip scanner (up to 512 MB via `/proc/self/pagemap`). Confirms **`RAM HEALTHY!`** or pinpoints the exact defective physical address range and saves `/roms/ram-health-report.txt` so you can request a custom Device Tree patch!
- **Cleaner Home Screen & Organized Settings Folders**
  - **`Browse Games`** is now right at the top of the Home Screen (1 tap of `A` from boot!).
  - **Settings** is neatly organized into **`System`** (including RG34XXSP **Lid Close Sleep**), **`Customization`**, **`Game Options`**, and **`Wi-Fi & SSH/SFTP`**.
- **Crackle-Free PortMaster Audio *(PortMaster Edition)***
  - Baked tuned `/etc/openal/alsoft.conf` (`period_size = 2048`, `periods = 4`, `mmap = false`) into PortMaster Edition to eliminate ALSA buffer-underrun crackling in OpenMW/Morrowind, Stardew Valley, and other OpenAL ports.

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

## Core Highlights (Included in Both Editions)

- **Full 720×480 graphical UI** across Home, Browse Games, Settings (`System` / `Customization` / `Game Options` / `Wi-Fi`), SD Card Transfer, Hardware RAM Test, System Info, Clock, Backups, Controls Guide, Input Tester, and Power Options.
- **Clamshell Hall-Sensor Lid Sleep & External PCF8563 RTC:** Close the lid to sleep (`s2idle`) and open to wake (toggleable in `Settings -> System -> Lid Close Sleep`), with persistent hardware time on the external `PCF8563` RTC (`/dev/rtc1`).
- **6 synced themes** (Indigo, Crimson, Emerald, Amber Gold, Ocean Blue, Monochrome) that update both the launcher and RetroArch's pitch-black neon theme together.
- **Live text size** (`Compact` / `Standard` / `Large`), **12h/24h clock** (`Y` in Date & Time), and theme-matched Volume & Brightness pop-up sliders on any screen.
- **Color-coded Game Browser** merging TF1 + TF2 (`SD2` badges) with 1-level subfolder support, Favorites (`Y`), Per-Game Core Picker (`X`), **Surprise Me!** random picker (`SELECT`), and last-5 Quick-Resume on Home.
- **Pick-up-and-play options:** Optional **Boot to Last Game** and **Auto Save & Load State** in `Settings -> Game Options` (hold `B` during boot to skip to Home anytime).
- **5 built-in boot splashes** with a live loading bar, plus custom `boot.jpg` / `boot.png` support, LLVM-free Mesa Panfrost, and corrected dual analog sticks + `X`/`Y` hardware button mapping.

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
| **SD Card Transfer** | `A` · `Y` · `SELECT` · `X` | Move · Copy · Move Whole Folder · Flip TF1 ↔ TF2 |
| **Anywhere** | `Close Lid` / `Open Lid` | Clamshell Sleep / Wake (`s2idle`, toggleable in `Settings -> System`) |
| **Anywhere** | `Vol +/-` · `Menu + Vol +/-` | Speaker Volume · Hardware PWM Brightness (saved automatically) |
| **Anywhere** | `Power` tap · `Power` hold 2.5s | Sleep / Wake · Safe Power Off (saves state + clean shutdown) |
| **Anywhere** | `Menu + Select` (hold 1.5s) | Force-Quit a Frozen Game |
| **In-Game** | `Menu + X` · `Menu + Start` (x2) | RetroArch Quick Menu · Quit to IndigOS |
| **In-Game** | `Menu + R1` · `Menu + L1` · `Menu + R2` | Save State · Load State · Fast-Forward |

---

## Quick Start Setup

1. **Download & Flash** — Grab the image matching your RG34XXSP's RAM (`lpddr4` or `lpddr3`) and preferred edition (`lite` or `portmaster`) from [Releases](../../releases) and flash it to a microSD card (TF1) with BalenaEtcher, Raspberry Pi Imager, Rufus, or `dd`.
2. **Expand `ROMS` (or Add a 2nd Card in TF2)** — To keep the download small, TF1's partition 3 (`ROMS`, FAT32) starts at 64 MB. Expand it with GParted/Disks (Linux), DiskGenius/MiniTool (Windows), or Disk Utility (Mac) — or simply pop any FAT32 / exFAT card into **TF2** and IndigOS mounts it automatically at `/roms2`!
3. **Boot Once & Add Games** — Power on once so IndigOS creates all your folders (`/GBA`, `/PS1`, `/SNES`, `/system`, `/saves`, `/backups`, etc.), then copy your legally owned ROMs (onto TF1 `/roms/`, TF2 `/roms2/`, or both!) and any needed BIOS files into `/roms/system` (exact lowercase names like `syscard3.pce`, `scph5501.bin`, `gba_bios.bin`).
4. **Optional — Setting up PortMaster *(PortMaster Edition)*** — Connect to Wi-Fi right from `Settings -> Wi-Fi & SSH/SFTP`, open `Browse Games -> PortMaster & Ports`, and select **`Install_PortMaster`**! It downloads the official PortMaster release and wires up all RG34XXSP controller/Panfrost hooks automatically.

> [!TIP]
> **Charging Tip:** Use a standard **5V/2A** charger and avoid high-wattage USB-C PD fast chargers.

<details>
<summary><b>Built-In Extras (Custom Boot Splash, On-Device Wi-Fi / SSH, Dual-SD Transfer, Backups, Custom PCF8563 Clock, DraStic)</b></summary>

- **Custom Boot Splash**
  - Rename any photo (`720×480` 3:2 looks sharpest, keep under ~2 MB) to lowercase `boot.jpg` or `boot.png` and place it in `/roms/config/`.
  - Pick Custom in `Settings -> Customization -> Boot Splash` and press `A` to preview. Keep the bottom ~80 px simple so the loading bar stays easy to read (missing or invalid files safely fall back to stock).
- **On-Device Wi-Fi & Wireless Transfers (SSH / SFTP)**
  - Open `Settings -> Wi-Fi & SSH/SFTP` to scan nearby networks and type your password with the built-in on-screen keyboard (or add SSID/Password pairs to `/roms/wifi.txt`).
  - Connect to `root@<IP>` (default password: `rg34xx`, change anytime via `passwd`) to drop games straight into `/roms/` or `/roms2/`. Wi-Fi stays 100% off whenever you aren't using it.
- **Dual-SD Transfer & One-Click Backups**
  - Open `Settings -> Game Options -> SD Card Transfer` to move/copy ROMs, subfolders, or saves between TF1 and TF2 with automatic RetroArch playlist relinking.
  - Back up your saves, save states, favorites, and configs into `/roms/backups/` (automatically mirrored to `/roms2/backups/` when TF2 is inserted!) anytime from `Settings -> Game Options -> Backup Saves & Configs`.
- **Custom Clock (External PCF8563 RTC + Optional Wi-Fi NTP Sync)**
  - Set any date/time in `Settings -> System -> Date & Time` (press `Y` for 12h/24h); persisted to the RG34XXSP's external `PCF8563` RTC (`/dev/rtc1`), SoC RTC (`/dev/rtc0`), and `/roms/config/saved_time`. Turning Wi-Fi on never overwrites your clock unless you explicitly press `X` to sync internet time.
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
  - **Linux Kernel & Device Trees:** Integrating the upstream/ROCKNIX `panel-mipi-dpi-spi` driver patch (context-refreshed for Linux `7.3.5`), LCD0 suspend pad release and status LED (`red:status`) patches, early `S05panel` module loading, and the shared RG34XXSP `.dtsi` plus 4 RAM/panel `.dts` files (clamshell Hall `PE7` lid switch, external `PCF8563` RTC, 180° right-stick axis flip, and `PA2`/`PA3` `X`/`Y` hardware fix).
  - **Userspace & Upstream v2.0–v2.2 Sync:** Porting the graphical `rg34xx-launcher` (`fb_ui.h`, `stb_truetype.h`, `minigames.h` and on-screen keyboard centered for `720×480`, dual-SD `TF1 + TF2` browser & transfer, on-device Wi-Fi scanner, Hardware RAM Health Test), `rg34xx-pad` (clamshell Hall-sensor lid sleep/wake + dual-stick calibration + 4-layer low-battery watcher using `red:status`), `rg34xx-splash`, `S90rg34xx-setup` (~3s clean-shutdown smart mount + `PCF8563` RTC), synced Ozone neon themes (`0004-ozone-indigos-themes.patch`), LLVM-free Mesa Panfrost, tuned OpenAL audio, and RG34XXSP PortMaster hooks (`0x1209/0x3400`).
  - **Build System & Documentation:** Buildroot defconfigs (`rg34xxsp_lpddr4_defconfig`, `rg34xxsp_lpddr4_portmaster_defconfig`, `rg34xxsp_lpddr3_defconfig`, `rg34xxsp_lpddr3_portmaster_defconfig` with `BR2_PACKAGE_IW=y`), `genimage` configs, `README.md`, `TECHNICAL.md`, and `CHANGELOG.md`.

> [!NOTE]
> **Testing on hardware and hitting a bug, crash, or boot issue? Please share your logs!**  
> Open an issue in [GitHub Issues](../../issues) and attach your `/roms/boot.log`, `/roms/launcher.log`, or `/roms/portmaster.log` (if using PortMaster). You can also run **`Settings -> System -> Hardware RAM Test`** right on the handheld in ~4 seconds — if it ever flags bad pages, attach `/roms/ram-health-report.txt` in an issue.

### Testing Status & Own Responsibility Warning
> [!CAUTION]
> **Not Fully Tested — Test Only on Your Own Responsibility:**
> This RG34XXSP port has **only been build- and compile-tested so far** and has **not yet been verified on physical Anbernic RG34XXSP hardware** (including `LPDDR4`/`LPDDR3` DRAM initialization, `v1`/`v2` LCD panel auto-detection, clamshell sleep/wake, analog stick polarity, PortMaster, charging/PMIC behavior, Wi-Fi, audio, and emulators). Because AI-assisted low-level bootloader, voltage regulator (`DCDC3`), kernel, and device-tree changes can cause boot failures, display/input issues, or hardware/SD card risks, **flashing and testing this build is strictly on your own responsibility**. Always verify your device's RAM variant and back up your SD card and saves before testing.

## Credits
Built on the shoulders of the open-source Linux handheld community — huge thanks to **drugarius (upstream IndigOS)**, **ROCKNIX**, **PortMaster**, **Mainline Linux**, **U-Boot**, **ARM Trusted Firmware**, **Buildroot**, **Mesa Panfrost**, **stb_image & stb_truetype**, and **RetroArch / libretro** contributors.

## License
IndigOS's original custom utilities (`rg34xx-launcher`, `rg34xx-pad`, `rg34xx-splash`), scripts, artwork, and build configurations are licensed under **[CC BY-NC-SA 4.0 (Non-Commercial)](LICENSE)** (`Copyright (c) 2026 drugarius`, adapted for Anbernic RG34XXSP) — free for personal and community use with credit, **no commercial selling or paid SD-card bundling** without written permission from upstream (`@drugarius` via [drugarius/IndigOS](https://github.com/drugarius/IndigOS/issues)). Upstream Linux, U-Boot, Mesa, and RetroArch components remain under their own original open-source licenses.

## Legal Disclaimer & No Warranty
This software, build tree, and any release images are provided **"AS IS"**, without warranty of any kind, express or implied. By downloading, building, flashing, or running this OS (including optional custom boot splash images, PortMaster ports, or extra downloaded cores), you accept full responsibility for any risk, including bricked hardware, charging/battery issues, SD card corruption, or data/save loss. Always back up your SD card and saves first.

No game ROMs, console BIOS/firmware files, commercial PC game files, proprietary stock OS files, or closed-source binaries are included. Piracy is not supported; users are solely responsible for supplying legally owned software. Not affiliated with or endorsed by Anbernic, Allwinner, Nintendo, Sony, or any other trademark holder.
