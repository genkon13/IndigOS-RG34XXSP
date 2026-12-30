# Diagnostic U-Boot boot script (with PE6 auto-detected ${fdtfile} and /override.dtb fallback):
# 1. Write a breadcrumb file to BOOT (proves U-Boot read Partition 1)
mw.l 0x42000000 0x4f4f4255
mw.l 0x42000004 0x4b4f5f54
fatwrite mmc 0:1 0x42000000 /uboot_ok.txt 8

# 2. Turn ON Green LED (PI12) and LCD Backlight (PD28)
gpio set PI12
gpio set PD28

# 3. Load Linux 7.3.5 kernel & auto-detected RG34XXSP Device Tree directly from FAT32 BOOT
fatload mmc 0:1 ${kernel_addr_r} /Image
if fatload mmc 0:1 ${fdt_addr_r} /override.dtb; then
  echo "Using manual /override.dtb"
else
  fatload mmc 0:1 ${fdt_addr_r} /${fdtfile}
fi

# 4. Boot Linux!
setenv bootargs "root=/dev/mmcblk0p2 rw rootwait rootfstype=ext4 console=tty0 console=ttyS0,115200 loglevel=7 panic=10"
booti ${kernel_addr_r} - ${fdt_addr_r}
