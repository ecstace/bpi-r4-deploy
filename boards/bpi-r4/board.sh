# Banana Pi BPI-R4 (4 GB, 8 GB, PoE), sourced by build.sh.

# common/patches/wifi/ patches this board takes (standard variant only).
# Ivan Mironov's mt76 tx_power patch (for BE14 cards with a bad EEPROM) is
# left out here.
WIFI_PATCHES="
	mac80211/0999-fix-mac80211-btwt-ap-mode-he-btwt-supported.patch
	hostapd/0264-wpa_s-add-btwt-join-command.patch
	mt76/9999-w-mt76-per-band-led-series.patch
"

board_tree() {
	local b=$REPO/boards/bpi-r4
	local crypto_config=$REPO/mtk-openwrt-feeds/feed/kernel/crypto-eip/Config.in

	add_common_tree_patches
	# MTK autobuild prepare already applies 999-dts-mt7988a-rfb-20 (NPU),
	# 999-dts-mt7988a-rfb-22 (EIP-197 inline), 999-pmdomain-01, and
	# 999-ppe-40..42. crypto-eip/Config.in only exposes inline EIP-197 on
	# RFB targets; allow BPI-R4 as well.
	if ! grep -qF 'TARGET_DEVICE_mediatek_filogic_DEVICE_bananapi_bpi-r4' "$crypto_config"; then
		sed -i '/depends on TARGET_mediatek_mt7988 ||/ s/$/ || TARGET_DEVICE_mediatek_filogic_DEVICE_bananapi_bpi-r4/' "$crypto_config"
	fi
	grep -qF 'TARGET_DEVICE_mediatek_filogic_DEVICE_bananapi_bpi-r4' "$crypto_config"
	\cp "$b"/patches/uboot/*.patch package/boot/uboot-mediatek/patches/
	\cp "$b"/patches/target/*.patch target/linux/mediatek/patches-6.12/
	\cp "$b/filogic.mk" target/linux/mediatek/image/filogic.mk

	# Ethernet/board LEDs: leds overlay on top of the NVMe one, PHY LED trigger
	sed -i 's/mt7988a-bananapi-bpi-r4-nvme$/mt7988a-bananapi-bpi-r4-nvme mt7988a-bananapi-bpi-r4-leds/' target/linux/mediatek/image/filogic.mk
	echo "CONFIG_LED_TRIGGER_PHY=y" >> target/linux/mediatek/filogic/config-6.12

	\cp "$b/arm-trusted-firmware-mediatek-Makefile" package/boot/arm-trusted-firmware-mediatek/Makefile

	echo "CONFIG_BLK_DEV_NVME=y" >> target/linux/mediatek/filogic/config-6.12
	[ "$VARIANT" = wired ] && echo "CONFIG_TASK_IO_ACCOUNTING=y" >> target/linux/mediatek/filogic/config-6.12
	return 0
}

board_packages() {
	[ "$VARIANT" = standard ] || return 0
	\cp -r "$REPO/common/packages/luci-app-wifimgr" feeds/luci/applications/luci-app-wifimgr
}

board_after_feeds() {
	return 0
}

board_config() {
	# The OpenWrt SDK is per target, so it covers the Pro 8X too
	# (published as release-sdk).
	[ "$VARIANT" = standard ] && echo "CONFIG_SDK=y" >> .config
	return 0
}
