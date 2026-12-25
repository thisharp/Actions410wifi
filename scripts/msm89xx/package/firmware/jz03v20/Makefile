include $(TOPDIR)/rules.mk

PKG_NAME:=jz03v20-firmware
PKG_VERSION:=1
PKG_RELEASE:=1
PKGARCH:=all
PKG_LICENSE:=Proprietary
PKG_BUILD_DIR:=$(BUILD_DIR)/$(PKG_NAME)

JZ03_FILES_DIR:=$(TOPDIR)/package/firmware/jz03v20/files

include $(INCLUDE_DIR)/package.mk

define Package/qcom-msm8916-modem-openstick-jz03v20-firmware
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=JZ03V20 modem firmware
endef

define Package/qcom-msm8916-openstick-jz03v20-wcnss-firmware
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=JZ03V20 WCNSS firmware
endef

define Package/qcom-msm8916-wcnss-openstick-jz03v20-nv
  SECTION:=firmware
  CATEGORY:=Firmware
  TITLE:=JZ03V20 WCNSS calibration data
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)/modem $(PKG_BUILD_DIR)/wcnss $(PKG_BUILD_DIR)/nv
	$(CP) $(JZ03_FILES_DIR)/modem/. $(PKG_BUILD_DIR)/modem/
	$(CP) $(JZ03_FILES_DIR)/wcnss/. $(PKG_BUILD_DIR)/wcnss/
	$(CP) $(JZ03_FILES_DIR)/nv/. $(PKG_BUILD_DIR)/nv/
endef

define Package/qcom-msm8916-modem-openstick-jz03v20-firmware/install
	$(INSTALL_DIR) $(1)/lib/firmware
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/modem/* $(1)/lib/firmware/
endef

define Package/qcom-msm8916-openstick-jz03v20-wcnss-firmware/install
	$(INSTALL_DIR) $(1)/lib/firmware
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/wcnss/* $(1)/lib/firmware/
endef

define Package/qcom-msm8916-wcnss-openstick-jz03v20-nv/install
	$(INSTALL_DIR) $(1)/lib/firmware/wlan/prima
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/nv/WCNSS_qcom_wlan_nv.bin \
		$(1)/lib/firmware/wlan/prima/WCNSS_qcom_wlan_nv.bin
endef

$(eval $(call BuildPackage,qcom-msm8916-modem-openstick-jz03v20-firmware))
$(eval $(call BuildPackage,qcom-msm8916-openstick-jz03v20-wcnss-firmware))
$(eval $(call BuildPackage,qcom-msm8916-wcnss-openstick-jz03v20-nv))
