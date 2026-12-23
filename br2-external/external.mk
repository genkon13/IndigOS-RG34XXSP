# Include custom packages (RetroArch, libretro cores, launcher, etc.) added under package/
include $(sort $(wildcard $(BR2_EXTERNAL_RG34XXSP_PATH)/package/*/*.mk))
