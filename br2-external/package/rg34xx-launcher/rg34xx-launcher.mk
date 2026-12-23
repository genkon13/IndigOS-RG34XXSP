################################################################################
#
# rg34xx-launcher
#
################################################################################

RG34XX_LAUNCHER_SITE = $(BR2_EXTERNAL_RG34XXSP_PATH)/package/rg34xx-launcher/src
RG34XX_LAUNCHER_SITE_METHOD = local
RG34XX_LAUNCHER_LICENSE = MIT

define RG34XX_LAUNCHER_BUILD_CMDS
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -Wextra -O2 \
		$(@D)/rg34xx-launcher.c -o $(@D)/rg34xx-launcher
	$(TARGET_CC) $(TARGET_CFLAGS) -Wall -Wextra -O2 \
		$(@D)/rg34xx-pad.c -o $(@D)/rg34xx-pad
endef

define RG34XX_LAUNCHER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/rg34xx-launcher \
		$(TARGET_DIR)/usr/bin/rg34xx-launcher
	$(INSTALL) -D -m 0755 $(@D)/rg34xx-pad \
		$(TARGET_DIR)/usr/bin/rg34xx-pad
endef

$(eval $(generic-package))
