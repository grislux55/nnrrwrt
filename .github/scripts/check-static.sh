#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

WITH_DEFCONFIG=0
if [ "${1:-}" = "--with-defconfig" ]; then
	WITH_DEFCONFIG=1
fi

fail() {
	echo "::error::$*" >&2
	exit 1
}

echo "[1/5] Checking shell scripts syntax (sh -n / bash -n) and shellcheck..."
bash_scripts=(
	.github/scripts/check-sanitization.sh
	.github/scripts/check-static.sh
)
posix_scripts=(
	scripts/apply-feed-patches.sh
	scripts/bump-feeds.sh
	scripts/sanitize-path.sh
	scripts/command_all.sh
)
mapfile -t airoha_scripts < <(find target/linux/airoha -type f \( -path '*/base-files/etc/board.d/*' -o -path '*/base-files/etc/init.d/*' -o -path '*/base-files/etc/hotplug.d/*' -o -path '*/base-files/etc/uci-defaults/*' -o -path '*/base-files/lib/preinit/*' -o -path '*/base-files/lib/upgrade/*.sh' -o -path '*/base-files/usr/libexec/platform/*' -o -path '*/base-files/usr/sbin/*' \) | sort)
custom_scripts=()
if [ -d package/base-files/files-nnrrwrt ]; then
	while IFS= read -r script; do
		custom_scripts+=("$script")
	done < <(find package/base-files/files-nnrrwrt -type f \( -path '*/etc/uci-defaults/*' -o -path '*/etc/board.d/*' -o -path '*/etc/init.d/*' -o -path '*/etc/hotplug.d/*' -o -path '*/usr/sbin/*' \) | sort)
fi

for s in "${bash_scripts[@]}"; do
	bash -n "$s"
done
for s in "${posix_scripts[@]}" "${airoha_scripts[@]}" "${custom_scripts[@]}"; do
	sh -n "$s"
done

if command -v shellcheck >/dev/null 2>&1; then
	shellcheck -S warning "${bash_scripts[@]}" "${posix_scripts[@]}"
	if [ "${#airoha_scripts[@]}" -gt 0 ]; then
		shellcheck -s sh -S error -e SC2148 "${airoha_scripts[@]}"
	fi
	if [ "${#custom_scripts[@]}" -gt 0 ]; then
		shellcheck -s sh -S error -e SC2148 "${custom_scripts[@]}"
	fi
else
	echo "[WARN] shellcheck not installed; skipped shellcheck pass"
fi

echo "[2/5] Checking GitHub workflows with actionlint..."
if command -v actionlint >/dev/null 2>&1; then
	actionlint .github/workflows/*.yml
else
	echo "[WARN] actionlint not installed; skipped workflow lint"
fi

echo "[3/5] Checking feeds.conf.default and target configs..."
[ ! -d files ] || fail "Top-level files/ overlay is forbidden; use patches/feeds/ or target/package base-files"
[ ! -d package/emortal/luci-app-cpufreq ] || fail "package/emortal/luci-app-cpufreq must not shadow feeds/luci; use patches/feeds/luci/"
grep -qE '^src-git[[:space:]]+nnrrwrt_drivers[[:space:]]+https://github\.com/grislux55/nnrrwrt-drivers\.git\^[0-9a-f]{40}$' feeds.conf.default || fail "feeds.conf.default missing pinned https://github.com/grislux55/nnrrwrt-drivers.git^<sha>"
grep -qE '^src-git[[:space:]]+nnrrwrt_packages[[:space:]]+https://github\.com/grislux55/nnrrwrt-packages\.git\^[0-9a-f]{40}$' feeds.conf.default || fail "feeds.conf.default missing pinned https://github.com/grislux55/nnrrwrt-packages.git^<sha>"
while IFS= read -r feed_line; do
	[[ "$feed_line" =~ ^src-git[[:space:]] ]] || continue
	[[ "$feed_line" =~ \^[0-9a-f]{40}$ ]] || fail "Unpinned src-git entry in feeds.conf.default: $feed_line"
done < feeds.conf.default
grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi=y$' configs/an7581.config || fail "an7581.config missing nokia_xg-040g-md-ubi"
grep -q '^# CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi-usb-sfp is not set$' configs/an7581.config || fail "an7581.config must leave nokia_xg-040g-md-ubi-usb-sfp unset"
[ -f configs/nnrrwrt-xg040g-md.config ] || fail "Missing configs/nnrrwrt-xg040g-md.config"
grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing nokia_xg-040g-md-ubi"
! grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi-usb-sfp=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config enables nokia_xg-040g-md-ubi-usb-sfp"
grep -q '^CONFIG_VERSION_DIST="NNRRWrt"$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing VERSION_DIST=NNRRWrt"
grep -q '^CONFIG_VERSION_HOME_URL="https://github.com/grislux55/nnrrwrt"$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing VERSION_HOME_URL"
grep -q '^CONFIG_PACKAGE_drill=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing drill"
grep -q '^CONFIG_PACKAGE_cpufreq=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing cpufreq"
grep -q '^CONFIG_PACKAGE_luci-app-cpufreq=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing luci-app-cpufreq"
grep -q '^CONFIG_PACKAGE_luci-app-nnrrwrt-advanced=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config missing luci-app-nnrrwrt-advanced"
! grep -q '^CONFIG_PACKAGE_luci-app-firewall-ppe=y$' configs/nnrrwrt-xg040g-md.config || fail "nnrrwrt-xg040g-md.config must not enable retired luci-app-firewall-ppe"
if grep -qE '^CONFIG_PACKAGE_(wpad|hostapd|wifi-scripts|wireless-regdb|iw|kmod-cfg80211|kmod-mac80211|kmod-mt76|kmod-mt79).*=[ym]$' configs/nnrrwrt-xg040g-md.config; then
	fail "nnrrwrt-xg040g-md.config must not enable wireless stack or drivers"
fi
grep -q '^define Device/nokia_xg-040g-md-ubi$' target/linux/airoha/image/an7581.mk || fail "an7581.mk missing Device/nokia_xg-040g-md-ubi"
grep -q 'DEVICE_PACKAGES' target/linux/airoha/image/an7581.mk || fail "an7581.mk missing DEVICE_PACKAGES"
[ -f configs/release.config ] || fail "Missing configs/release.config"
[ -f configs/debug-lockdep.config ] || fail "Missing configs/debug-lockdep.config"
grep -q '^CONFIG_KERNEL_PROVE_LOCKING=y$' configs/debug-lockdep.config || fail "configs/debug-lockdep.config missing CONFIG_KERNEL_PROVE_LOCKING=y"
[ -f target/linux/airoha/an7581/base-files/etc/sysctl.d/20-nnrrwrt-net.conf ] || fail "Missing AN7581 network sysctl drop-in"
while IFS= read -r sysctl_file; do
	while IFS= read -r sline; do
		[[ -z "$sline" || "$sline" =~ ^[[:space:]]*# ]] && continue
		[[ "$sline" =~ ^[a-z0-9._-]+=[0-9[:space:]]+$ ]] || fail "Invalid sysctl line in $sysctl_file: $sline"
	done < "$sysctl_file"
done < <(find target/linux/airoha -path '*/base-files/etc/sysctl.d/*.conf' -type f | sort)

echo "[4/5] Checking target/linux/airoha/patches-6.18 patch series..."
patch_count=0
while IFS= read -r pfile; do
	patch_count=$((patch_count + 1))
	base="$(basename "$pfile")"
	[[ "$base" =~ ^[0-9]{3}.*\.patch$ ]] || fail "Invalid patch filename format: $pfile"
	[ -s "$pfile" ] || fail "Empty patch file: $pfile"
	grep -qE '^(---|\+\+\+|diff --git )' "$pfile" || fail "Invalid diff header in patch: $pfile"
done < <(find target/linux/airoha/patches-6.18 -maxdepth 1 -type f | sort)
[ "$patch_count" -gt 0 ] || fail "No patches found in target/linux/airoha/patches-6.18"
echo "[OK] Verified $patch_count kernel patches in target/linux/airoha/patches-6.18"

feed_patch_count=0
if [ -d patches/feeds ]; then
	while IFS= read -r pfile; do
		feed_patch_count=$((feed_patch_count + 1))
		base="$(basename "$pfile")"
		[[ "$base" =~ ^[0-9]{3}.*\.patch$ ]] || fail "Invalid feed patch filename format: $pfile"
		[ -s "$pfile" ] || fail "Empty feed patch file: $pfile"
		grep -qE '^(---|\+\+\+|diff --git )' "$pfile" || fail "Invalid diff header in feed patch: $pfile"
	done < <(find patches/feeds -mindepth 2 -maxdepth 2 -type f | sort)
fi
[ "$feed_patch_count" -gt 0 ] || fail "No feed patches found under patches/feeds"
echo "[OK] Verified $feed_patch_count feed patches in patches/feeds"

echo "[5/5] Checking kconfig / defconfig consistency..."
if [ "$WITH_DEFCONFIG" -eq 1 ]; then
	backup_cfg=""
	if [ -f .config ]; then
		backup_cfg="$(mktemp)"
		cp .config "$backup_cfg"
	fi
	restore_cfg() {
		if [ -n "$backup_cfg" ] && [ -f "$backup_cfg" ]; then
			mv "$backup_cfg" .config
		fi
	}
	trap restore_cfg EXIT

	./scripts/kconfig.pl + configs/an7581.config configs/release.config > .config
	make defconfig
	grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi=y$' .config || fail "make defconfig dropped nokia_xg-040g-md-ubi"
	! grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi-usb-sfp=y$' .config || fail "make defconfig enabled nokia_xg-040g-md-ubi-usb-sfp"
	echo "[OK] make defconfig preserved baseline an7581 XG-040G-MD profiles"

	cp configs/nnrrwrt-xg040g-md.config .config
	make defconfig
	grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi=y$' .config || fail "nnrrwrt-xg040g-md defconfig dropped nokia_xg-040g-md-ubi"
	! grep -q '^CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi-usb-sfp=y$' .config || fail "nnrrwrt-xg040g-md defconfig enabled nokia_xg-040g-md-ubi-usb-sfp"
	grep -q '^CONFIG_VERSION_DIST="NNRRWrt"$' .config || fail "nnrrwrt-xg040g-md defconfig dropped VERSION_DIST"
	grep -q '^CONFIG_PACKAGE_airoha-ponctl=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing airoha-ponctl"
	grep -q '^CONFIG_PACKAGE_airoha-pond=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing airoha-pond"
	grep -q '^CONFIG_PACKAGE_luci-app-pon=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-pon"
	grep -q '^CONFIG_PACKAGE_luci-app-iptv=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-iptv"
	grep -q '^CONFIG_PACKAGE_luci-app-nnrrwrt-advanced=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-nnrrwrt-advanced"
	[ -f package/feeds/nnrrwrt_packages/luci-app-nnrrwrt-advanced/Makefile ] || fail "feed is missing luci-app-nnrrwrt-advanced"
	[ ! -e package/feeds/nnrrwrt_packages/luci-app-firewall-ppe ] || fail "feed still contains retired luci-app-firewall-ppe"
	grep -q '^CONFIG_PACKAGE_luci-app-ledtrig-usbport=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-ledtrig-usbport"
	grep -q '^CONFIG_PACKAGE_luci-app-nnrrwrt-dashboard=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-nnrrwrt-dashboard"
	grep -q '^CONFIG_PACKAGE_drill=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing drill"
	grep -q '^CONFIG_PACKAGE_cpufreq=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing cpufreq"
	grep -q '^CONFIG_PACKAGE_luci-app-cpufreq=y$' .config || fail "nnrrwrt-xg040g-md defconfig missing luci-app-cpufreq"
	if grep -qE '^CONFIG_PACKAGE_(wpad|hostapd|wifi-scripts|wireless-regdb|iw|kmod-cfg80211|kmod-mac80211|kmod-mt76|kmod-mt79).*=[ym]$' .config; then
		fail "nnrrwrt-xg040g-md defconfig unexpectedly enabled wireless stack or drivers"
	fi
	echo "[OK] make defconfig verified nnrrwrt-xg040g-md config"
else
	echo "[INFO] Skipping make defconfig (pass --with-defconfig after feeds install)"
fi

echo "[OK] All static checks passed."
