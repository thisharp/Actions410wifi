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
# 启用普通 OpenVPN 和 LuCI 协议包（不启用 DCO）
# =========================================================
cd "$GITHUB_WORKSPACE/openwrt" || exit 1

for pkg in \
  luci-app-openvpn \
  luci-proto-openvpn \
  openvpn-mbedtls \
  openvpn-openssl \
  openvpn-wolfssl \
  kmod-ovpn-dco \
  kmod-ovpn-backports; do
  sed -i "/^CONFIG_PACKAGE_${pkg}[= ]/d" .config
done

# 只启用 OpenSSL 版本，避免 OpenVPN 多个加密变体冲突
cat >> .config <<'EOF'
CONFIG_PACKAGE_luci-proto-openvpn=y
CONFIG_PACKAGE_openvpn-openssl=y
CONFIG_PACKAGE_kmod-tun=y
EOF

# 移除所有 DCO 内核配置，保持普通 OpenVPN 测试结果干净
sed -i '/^CONFIG_KERNEL_OVPN=/d' .config
sed -i '/^CONFIG_OVPN=/d' .config
sed -i '/^CONFIG_PACKAGE_kmod-ovpn/d' .config

for cfg in target/linux/msm89xx/config-* target/linux/generic/config-*; do
  [ -f "$cfg" ] || continue
  sed -i '/^CONFIG_OVPN=/d' "$cfg"
done
