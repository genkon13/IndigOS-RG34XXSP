# IndigOS (v1.2) - Anbernic RG34XXSP

**IndigOS** is a minimal, fast-booting custom Linux OS built from scratch for the **Anbernic RG34XXSP** (Allwinner H700, 3.4" 720×480 3:2 IPS clamshell, Mali-G31 MP2).

Ships as **two ready-to-flash builds** — one for **2 GB LPDDR4 (1.1 V)** units and one for **1 GB LPDDR3 (1.2 V)** revised units — with **automatic v1 / v2 LCD panel detection via the hardware `PE6` strap** in U-Boot (plus manual `/override.dtb` fallback).

Boots straight into a lightweight custom framebuffer launcher with clean RetroArch (Ozone UI), **18 pre-tuned libretro cores**, clamshell Hall-sensor lid sleep/wake, live accent themes, optional Online Core Downloader, and optional standalone DraStic support — no heavy desktop environments, no bloat, and zero background Wi-Fi drain.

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

## Core Stack
- **Bootloader:** Mainline U-Boot `2026.01` + ARM Trusted Firmware `v2.12.0`
  - Dedicated LPDDR4 (1.1 V) and LPDDR3 (1.2 V) SPL builds
  - Automatic v1 / v2 panel DTB selection via `PI14` reset pulse + `PE6` pull-up strap (`CONFIG_ANBERNIC_RG34XXSP_DT_SELECTION`) + `/override.dtb` manual override
  - AXP717 charge-only boot support + TF1 (`mmc0`) & TF2 (`mmc2`) support
- **Kernel:** Mainline Linux `7.3.5` + open-source H700 patches
  - All 4 ARM Cortex-A53 cores up to 1.5 GHz (`schedutil`)
  - Generic MIPI-DPI/SPI panel driver (`panel-mipi` module loaded early via `S05panel`) with verified RG34XXSP v1 & v2 720×480 3:2 panel firmware blobs + LCD0 suspend pad release (`PD0`–`PD27` `io_disabled`)
  - Open-source Mesa Panfrost GPU driver (OpenGL ES 3.1, direct KMS/DRM/GBM)
  - Clamshell Hall magnetic lid switch (`PE7` / `SW_LID`, `s2idle` sleep on close + kernel wake on open) and external `PCF8563` RTC (`0x51`)
  - Dual analog sticks (with RG34XXSP 180°-rotated right-stick polarity handled in DTS) + `L3`/`R3`
  - Full AXP717 PMIC support (live battery %, voltage, charging status, clean hardware power-off, power-key wake)
  - Hardware PWM backlight dimming on `PD28` (0–2499 smooth range)
  - Realtek `RTL8821CS` SDIO Wi-Fi module (loaded on demand)
  - 512 MB LZ4 zram swap + automatic FAT32 `fsck` on boot
- **Userspace:** Minimal Buildroot `2026.02.3` LTS (BusyBox + glibc + eudev, 512 MB ext4 rootfs)
- **Launcher & Daemon:** Custom C framebuffer launcher (`rg34xx-launcher`) + unified dual-analog gamepad / lid / volume / PWM brightness / sleep & power daemon (`rg34xx-pad`)
- **RetroArch:** `v1.22.2` (720×480 / 3:2 configured) with patched `udev_joypad.c` (`SYN_DROPPED` recovery) + patched `drm_ctx.c` (GBM fast-forward fix) + HTTPS Online Updater (`mbedTLS`)

See [`CHANGELOG.md`](CHANGELOG.md) for a complete list of every change made for the Anbernic RG34XXSP port.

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
| **Launcher** | A / Start | Launch / Confirm |
| **Launcher** | Left / Right | Cycle Themes / Settings / Flip System Info Pages |
| **Launcher** | B | Back |
| **Global** | `Close Lid` / `Open Lid` | Sleep / Wake (`s2idle`, toggleable in **Settings & Themes**) |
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
3. **First Boot:** Automatically creates `/NES`, `/SNES`, `/Genesis`, `/PCE`, `/Dreamcast`, `/GB`, `/GBC`, `/GBA`, `/NDS`, `/PS1`, `/N64`, `/PSP`, `/GameCube`, `/system`, `/saves`, `/states`, and `/config` on `ROMS`.
4. **Add Your Own ROMs & BIOS:** Copy legally owned ROMs to their system folders and BIOS files to `/system` (Linux is case-sensitive).
5. **Optional - Online Core Downloader:** Toggle Wi-Fi ON in the launcher, open **RetroArch -> Online Updater -> Update Core Info Files**, then open **Core Downloader**. *(All 18 built-in IndigOS cores are locked via `.lck` so they cannot be overwritten.)*
6. **Optional - Standalone DraStic:** Drop your own `aarch64` DraStic files into `/roms/drastic/` (so `/roms/drastic/drastic` exists).
7. **Optional - Multi-Network Wi-Fi & SSH/SFTP:** Edit `wifi.txt` in the root of `ROMS` with one or more `SSID` + `Password` pairs, then toggle **Wi-Fi & SSH/SFTP** in the launcher. Default root password: `rg34xx` (change anytime via `passwd`).
8. **Battery & Charging Tip:** Recharge with a standard **5V/2A** charger (avoid USB-C PD fast chargers).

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

## Credits
Built on the shoulders of the open-source Linux handheld community — huge thanks to **ROCKNIX**, **Mainline Linux**, **U-Boot**, **ARM Trusted Firmware**, **Buildroot**, **Mesa Panfrost**, and **RetroArch / libretro** contributors.

## Legal Disclaimer & No Warranty
This software, build tree, and any release images are provided **"AS IS"**, without warranty of any kind, express or implied. By downloading, building, flashing, or running this OS, you accept full responsibility for any risk, including bricked hardware, charging/battery issues, SD card corruption, or data/save loss. Always back up your SD card and saves first.

No game ROMs, console BIOS/firmware files, proprietary stock OS files, or closed-source binaries are included. Piracy is not supported; users are solely responsible for supplying legally owned software. Not affiliated with or endorsed by Anbernic, Allwinner, Nintendo, Sony, or any other trademark holder.
