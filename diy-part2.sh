#!/bin/bash
#

# Modify default IP
sed -i 's/192.168.1.1/192.168.10.1/g' package/base-files/files/bin/config_generate

# eth0
sed -i "s/ucidef_set_interface_lan 'eth0'/ucidef_set_interface_lan 'br-lan'/" package/base-files/files/etc/board.d/99-default_network

# Modify default theme
sed -i 's/luci-theme-material/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

sed -i 's/^\(\s*option script_timeout\s*\)[0-9]*/\1300/' package/network/services/uhttpd/files/uhttpd.config
sed -i 's/^\(\s*option network_timeout\s*\)[0-9]*/\1120/' package/network/services/uhttpd/files/uhttpd.config

# 北大源
cp -r "$GITHUB_WORKSPACE/scripts/files-8916" "$GITHUB_WORKSPACE/openwrt/files"


# 压制 GCC 14 类型错误 / dtc 参数（独立补丁）
[ -f include/toplevel.mk ] || cd "$GITHUB_WORKSPACE/openwrt" || exit 1
patch -p1 --forward < "$GITHUB_WORKSPACE/scripts/msm89xx/patches/001-libnftnl-no-error-incompatible-pointer-types.patch" || {
	echo "::error::001-libnftnl-no-error-incompatible-pointer-types.patch failed to apply: upstream libnftnl Makefile has drifted; re-sync scripts/msm89xx/patches/001-libnftnl-no-error-incompatible-pointer-types.patch"
	exit 1
}

patch -p1 --forward < "$GITHUB_WORKSPACE/scripts/msm89xx/patches/002-image-mk-remove-graph-child-address.patch" || {
	echo "::error::002-image-mk-remove-graph-child-address.patch failed to apply: upstream image.mk has drifted; re-sync scripts/msm89xx/patches/002-image-mk-remove-graph-child-address.patch"
	exit 1
}

patch -p1 --forward < "$GITHUB_WORKSPACE/scripts/msm89xx/patches/003-pulseaudio-init-no-disallow-module-loading.patch" || {
	echo "::error::003-pulseaudio-init-no-disallow-module-loading.patch failed to apply: upstream pulseaudio.init has drifted; re-sync scripts/msm89xx/patches/003-pulseaudio-init-no-disallow-module-loading.patch"
	exit 1
}

cp "$GITHUB_WORKSPACE/scripts/msm89xx/patches/300-bluez-main-conf-secure-connections-off.patch" "$GITHUB_WORKSPACE/openwrt/feeds/packages/utils/bluez/patches/300-bluez-main-conf-secure-connections-off.patch"

cp "$GITHUB_WORKSPACE/scripts/msm89xx/patches/005-pulseaudio-system-pa-auth-anonymous.patch" "$GITHUB_WORKSPACE/openwrt/feeds/packages/sound/pulseaudio/patches/005-pulseaudio-system-pa-auth-anonymous.patch"

cp "$GITHUB_WORKSPACE/scripts/msm89xx/patches/007-pulseaudio-system-pa-disable-module-detect.patch" "$GITHUB_WORKSPACE/openwrt/feeds/packages/sound/pulseaudio/patches/007-pulseaudio-system-pa-disable-module-detect.patch"

patch -p1 --forward < "$GITHUB_WORKSPACE/scripts/msm89xx/patches/006-pulseaudio-tools-add-libpulse-depends.patch" || {
	echo "::error::006 pulseaudio-tools libpulse depends patch failed"
	exit 1
}

# =========================================================
# 清理旧配置并启用 OpenVPN、LuCI 协议包及 DCO 加速支持
# =========================================================
cd "$GITHUB_WORKSPACE/openwrt" || exit 1

PKGS=(
  "luci-proto-openvpn"
  "openvpn-openssl"
  "luci-i18n-openvpn-zh-cn"
  "kmod-udptunnel4"
  "kmod-udptunnel6"
  "kmod-crypto-aead"
  "kmod-crypto-gcm"
  "kmod-crypto-chacha20poly1305"
)

for pkg in "${PKGS[@]}"; do
  sed -i "/^CONFIG_PACKAGE_${pkg}[= ]/d" .config
  echo "CONFIG_PACKAGE_${pkg}=y" >> .config
done

# 清理旧版 LuCI OpenVPN 应用残留
sed -i '/^CONFIG_PACKAGE_luci-app-openvpn[= ]/d' .config

# 去掉多余的 passwall 残留选项
sed -i '/^CONFIG_PACKAGE_luci-app-passwall_/d' .config

# 清理第三方 feeds 中残缺的 ovpn-dco，避免重复包冲突
rm -rf feeds/kenzo/ovpn-dco* package/feeds/kenzo/ovpn-dco*
rm -rf feeds/small/ovpn-dco* package/feeds/small/ovpn-dco*
rm -rf feeds/packages/kernel/ovpn-dco* package/feeds/packages/ovpn-dco*

# 如果主源码树提供 ovpn-dco，则启用包模块；否则启用 Linux 7.3 主线 OVPN
if [ -d "package/kernel/ovpn-dco" ]; then
  echo ">>> 检测到主仓库自带 package/kernel/ovpn-dco，启用 kmod-ovpn-dco"
  sed -i '/^CONFIG_PACKAGE_kmod-ovpn-dco[= ]/d' .config
  echo "CONFIG_PACKAGE_kmod-ovpn-dco=y" >> .config
else
  echo ">>> 未发现独立 ovpn-dco 包，启用 Linux 7.3 主线 CONFIG_OVPN"
  sed -i '/^CONFIG_KERNEL_OVPN[= ]/d' .config
  sed -i '/^CONFIG_OVPN[= ]/d' .config
  echo "CONFIG_OVPN=m" >> .config

  for cfg in target/linux/msm89xx/config-* target/linux/generic/config-*; do
    if [ -f "$cfg" ]; then
      sed -i '/^CONFIG_OVPN[= ]/d' "$cfg"
      echo "CONFIG_OVPN=m" >> "$cfg"
    fi
  done
fi
