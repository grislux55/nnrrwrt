# NNRRWrt (Next-gen Network Routing & Relay Wrt)

[English](README.md) | 简体中文

**NNRRWrt** 是面向 **Nokia XG-040G-MD**（Airoha AN7581 UBI）的 Linux 6.18 光猫主路由与中继固件，同时兼容其他 Airoha AN7581 / AN7583 机型，基于 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 与 [PonWrt](https://github.com/pbs05/ponwrt) 构建。

## ⚠️ 刷机风险

刷写固件前备份原厂固件及设备数据。刷写固件或修改 PON 配置可能导致设备无法启动、配置或设备数据丢失，以及 PON 无法注册。

接入网络时使用已获授权的设备和 PON 身份，并遵守当地法律法规及运营商要求。请勿复制他人设备身份或干扰运营商网络运行。

## 仓库与职责划分

| 仓库 | Feed / 定位 | 职责说明 |
| --- | --- | --- |
| [`grislux55/nnrrwrt`](https://github.com/grislux55/nnrrwrt) | 主固件构建仓 | ImmortalWrt 构建框架、Linux 6.18 Airoha PPE/QDMA/P-bit 内核补丁、Nokia XG-040G-MD 配置、系统安全默认策略与四段式 CI/Release 工作流 |
| [`grislux55/nnrrwrt-drivers`](https://github.com/grislux55/nnrrwrt-drivers) | `nnrrwrt_drivers` | Airoha AN7581/AN7583 xPON MAC 控制器（`kmod-airoha-xpon`，支持 `pon0-*` LED 触发器状态重放）与光前端（`EN7572` / `GN28L95` / `UX3363`）内核驱动及微码 |
| [`grislux55/nnrrwrt-packages`](https://github.com/grislux55/nnrrwrt-packages) | `nnrrwrt_packages` | Rust OMCI/OAM 协议守护进程（`airoha-pond`）、`ponctl`、`airoha-pon-debug`、双栈隔离 TR-069 CWMP 沙盒（`airoha-tr069-fake` + LuCI）、网关仪表盘 `luci-app-nnrrwrt-dashboard`、`luci-app-pon` 与 `luci-app-iptv` |
| [`pbs05/an758x-stock2ubi`](https://github.com/pbs05/an758x-stock2ubi) | 上游迁入工具 | 原厂闪存备份与免拆原位迁入 UBI 布局工具 |
| [`pbs05/uboot-an758x`](https://github.com/pbs05/uboot-an758x) | 上游引导程序 | Airoha AN758x BL2/FIP U-Boot 与 Web 恢复固件 |

## 功能特性（Nokia XG-040G-MD 配置）

- **硬件流卸载与长时运行稳定性**：默认启用 Airoha PPE 硬件流表卸载（开启 `FLOW_STATS` 与可调 `bind_rate`）、PON 多 GEM 动态 P-bit 硬件元数据卸载、EIP-93 硬件加解密 + ARM64 NEON AES、QDMA/PON 静态 4 核 IRQ 亲和绑定 + RPS/XPS、可配置 TCP BBR 与 FullCone NAT；内建 QDMA RX 环过消费/空环恢复与全 32 队列 IRQ Bank 绑定修复，修复高负载长时运行下行断流。
- **三种标准组网与 IPTV 边界隔离**：默认采用光猫主路由（`pon0` WAN + `br-lan` `192.168.1.1/24`），支持透明光猫桥接与旁路中继模式，并在 `firewall4` 桥接流表中排除隔离网桥 `br-iptv`。
- **双栈 OMCI 通道与隔离态 TR-069 沙盒**：`airoha-pond` 解析双栈管理通道（`ME 134/136/340/347`），配合 `airoha-tr069-fake` 在独立路由表与防火墙区域内运行持久化虚拟 CWMP 模型并输出 `/tmp` 环形脱敏审计日志。
- **网关仪表盘、10 颗 LED 控制与 UBI 备份**：内置 `luci-app-nnrrwrt-dashboard` 实时首页总览、10 颗物理 LED LuCI 管控（含 EN8811H PHY `LED0` 驱动的 `LAN1` 2.5G 灯与保配置升级自动回填）、关键五卷（`bosa`/`ri`/`fip`/`ubootenv`/`ubootenv2`）只读 `.tar.gz` 备份，并在未配置时停用 Tailscale / DDNS 自启后台进程。

## 支持设备

| SoC | 设备 | Profile | 原厂校准/身份数据分区 |
| --- | --- | --- | --- |
| AN7581 | **Nokia XG-040G-MD UBI**（主目标机型） | `nokia_xg-040g-md-ubi`、`nokia_xg-040g-md-ubi-usb-sfp`（默认不构建） | `bosa`、`ri` |
| AN7581 | Nokia XG-040G-TF UBI | `nokia_xg-040g-tf-ubi` | `bosa`、`ri` |
| AN7581 | FiberHome HG5382A | `fiberhome_hg5382a` | `factory` |
| AN7581 | FiberHome HG5585F CT | `fiberhome_hg5585f-ct` | `factory` |
| AN7581 | FiberHome HG5585F CU | `fiberhome_hg5585f-cu` | `factory` |
| AN7581 | Gemtek XG2010G | `gemtek_xg2010g` | `dsd` |
| AN7581 | UnionMan UNG00A | `unionman_ung00a` | `reservearea` |
| AN7581 | ZNXT ZN504XG-D | `znxt_zn504xg-d` | `reservearea` |
| AN7581 | ZNXT ZN515XG-D | `znxt_zn515xg-d` | `reservearea` |
| AN7581 | H3C HM2004-DU | `h3c_hm2004-du` | `factory` |
| AN7583 | Nokia XG-040G-MF | `nokia_xg-040g-mf`、`nokia_xg-040g-mf-ubi` | `bosa`、`ri` |

## 编译

```sh
# 1. 安装编译依赖（Debian/Ubuntu；构建入口已内置 WSL2 空格 PATH 自动清洗）
sudo apt update -y
sudo apt full-upgrade -y
sudo apt install -y ack antlr3 asciidoc autoconf automake autopoint binutils bison build-essential \
  bzip2 ccache clang cmake cpio curl device-tree-compiler ecj fastjar flex gawk gettext gcc-multilib \
  g++-multilib git gnutls-dev gperf haveged help2man intltool lib32gcc-s1 libc6-dev-i386 libelf-dev \
  libglib2.0-dev libgmp3-dev libltdl-dev libmpc-dev libmpfr-dev libncurses-dev libpython3-dev \
  libreadline-dev libssl-dev libtool libyaml-dev libz-dev lld llvm lrzsz mkisofs msmtp nano \
  ninja-build p7zip p7zip-full patch pkgconf python3 python3-pip python3-ply python3-docutils \
  python3-pyelftools qemu-utils re2c rsync scons squashfs-tools subversion swig texinfo uglifyjs \
  upx-ucl unzip vim wget xmlto xxd zlib1g-dev zstd

# 或使用 ImmortalWrt 一键脚本初始化编译环境
sudo bash -c 'bash <(curl -s https://build-scripts.immortalwrt.org/init_build_environment.sh)'

# 2. 拉取 NNRRWrt 源码
git clone https://github.com/grislux55/nnrrwrt.git
cd nnrrwrt

# 3. 更新、打补丁并安装 feeds（软件包源）
# （全部 feed 已锁定 SHA；若本地已有 feeds/ 目录，刷新时需加 -f 参数）
./scripts/feeds update -a
./scripts/apply-feed-patches.sh
./scripts/feeds install -a

# 4. 选择构建配置
# 方式 A（推荐）：Nokia XG-040G-MD（标准 UBI）配置
# USB-SFP 变体默认不构建；复制后在 .config 末尾追加 CONFIG_TARGET_DEVICE_airoha_an7581_DEVICE_nokia_xg-040g-md-ubi-usb-sfp=y 即可一并构建
cp configs/nnrrwrt-xg040g-md.config .config

# 方式 B：通用 AN7581 / AN7583 全机型发布配置
# ./scripts/kconfig.pl + configs/an7581.config configs/release.config > .config
# ./scripts/kconfig.pl + configs/an7583.config configs/release.config > .config

# 5. 生成完整配置并并行编译
make defconfig
make -j"$(nproc)"
```

编译产物输出至 `bin/targets/airoha/an7581/`（或 `bin/targets/airoha/an7583/`）。

## 刷入、备份与默认访问

使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂闪存并安装 UBI 布局。启动镜像和 Web 恢复界面由 [AN758x U-Boot](https://github.com/pbs05/uboot-an758x) 提供。

- **默认管理入口**：`http://192.168.1.1` 或 `https://192.168.1.1`（默认关闭强制跳转 `redirect_https=0`，账号 `root` 初始无密码，首次登录后请立即设置管理密码）
- **默认系统参数**：主机名 `NNRRWrt`，时区 `Asia/Shanghai`（`CST-8`），SSH 仅监听 `lan` 侧接口
- **板级校准与关键卷备份/恢复**：刷入固件后，可通过 U-Boot Web 或 LuCI **网络 → PON → 配置 → PON 板级数据** 恢复/导出 Nokia `bosa` 与 `ri` 卷，或只读导出包含 `bosa`/`ri`/`fip`/`ubootenv`/`ubootenv2` 及 SHA-256 清单的五卷 `.tar.gz` 备份包。烽火机型 `factory` 需先经 [FiberHome Factory](https://github.com/pbs05/fiberhome-factory) 转换后再写入 `factory` 卷。

## 致谢

- 上游基础发行版：[ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 与 [OpenWrt](https://openwrt.org/)
- 上游 Airoha PON 平台与驱动基线：[pbs05/ponwrt](https://github.com/pbs05/ponwrt)、[pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) 与 [pbs05/openwrt-pon-userspace](https://github.com/pbs05/openwrt-pon-userspace)
