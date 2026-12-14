# NNRRWrt (Next-gen Network Routing & Relay Wrt)

English | [简体中文](README_zh.md)

**NNRRWrt** is an optical gateway, main-router, and relay firmware for **Nokia XG-040G-MD** (Airoha AN7581) and compatible Airoha AN7581 / AN7583 PON devices, tracking the latest upstream Linux kernel and [ImmortalWrt](https://github.com/immortalwrt/immortalwrt).

## Features

- **Mainline Kernel & Modern Network Stack**: Tracks the latest Linux kernel and ImmortalWrt mainline, with TCP BBRv3 congestion control, FullCone NAT, hardware crypto offload, and native XDP support.
- **AN7581 Hardware Offload**: Enables Airoha PPE hardware flow offloading across routed, bridged, and PON priority paths, paired with low-latency adaptive interrupt coalescing and selective offload bypass rules.
- **Unified Hardware & Software QoS**: Integrates QDMA hardware traffic shaping, per-client MAC hardware rate limiting, and software SQM (CAKE / FQ-CoDel) under a unified LuCI interface.
- **Flexible Topologies & Isolation**: Supports optical main-router, transparent bridge, and bypass relay modes, dedicated IPTV bridge isolation, dual-stack OMCI/OAM line management, and an isolated TR-069 virtual sandbox.
- **Optical Gateway Dashboard & Board Tools**: Ships with a real-time port, optical telemetry, traffic, and offload dashboard, system thermal throttling, physical LED management, read-only critical partition backup, and device self-diagnostics.

## Notice

Back up the stock firmware and device calibration/identity data before flashing. Improper flashing or PON configuration can prevent booting or PON registration.

Use authorized devices and PON identities in compliance with local regulations and operator requirements. Do not clone another device's identity or disrupt operator networks.

## Repositories

| Repository | Role | Description |
| --- | --- | --- |
| [`grislux55/nnrrwrt`](https://github.com/grislux55/nnrrwrt) | Main Firmware | Build system, Airoha kernel patches, device profiles, and default configuration |
| [`grislux55/nnrrwrt-drivers`](https://github.com/grislux55/nnrrwrt-drivers) | `nnrrwrt_drivers` | Out-of-tree Airoha AN7581/AN7583 xPON MAC and optical frontend kernel drivers |
| [`grislux55/nnrrwrt-packages`](https://github.com/grislux55/nnrrwrt-packages) | `nnrrwrt_packages` | PON protocol daemons, CLI utilities, TR-069 sandbox, and LuCI applications |
| [`pbs05/an758x-stock2ubi`](https://github.com/pbs05/an758x-stock2ubi) | Upstream Tool | Stock flash backup and in-place UBI migration utility |
| [`pbs05/uboot-an758x`](https://github.com/pbs05/uboot-an758x) | Upstream Bootloader | Bootloader and Web recovery interface for Airoha AN758x |

## Supported Devices

- **Primary target**: Nokia XG-040G-MD UBI (AN7581)
- **Compatible AN7581**: Nokia XG-040G-TF UBI, FiberHome HG5382A / HG5585F (CT / CU), Gemtek XG2010G, UnionMan UNG00A, ZNXT ZN504XG-D / ZN515XG-D, H3C HM2004-DU
- **Compatible AN7583**: Nokia XG-040G-MF

## Install & Build

Prebuilt images and version details are published on [GitHub Releases](https://github.com/grislux55/nnrrwrt/releases). Use [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) for initial UBI migration and [AN758x U-Boot](https://github.com/pbs05/uboot-an758x) for Web recovery. Default Web UI: `http://192.168.1.1` (user `root`, empty initial password; set a password on first login).

```sh
# Initialize build environment (Debian/Ubuntu)
sudo bash -c 'bash <(curl -s https://build-scripts.immortalwrt.org/init_build_environment.sh)'

git clone https://github.com/grislux55/nnrrwrt.git
cd nnrrwrt
./scripts/feeds update -a && ./scripts/apply-feed-patches.sh && ./scripts/feeds install -a

cp configs/nnrrwrt-xg040g-md.config .config
make defconfig
make -j"$(nproc)"
```

For generic multi-device builds, merge `configs/an7581.config` or `configs/an7583.config` with `configs/release.config` using `./scripts/kconfig.pl`.

## Credits

- [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) & [OpenWrt](https://openwrt.org/)
- [pbs05/ponwrt](https://github.com/pbs05/ponwrt), [pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers), and [pbs05/openwrt-pon-userspace](https://github.com/pbs05/openwrt-pon-userspace)
