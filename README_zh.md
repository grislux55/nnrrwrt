# NNRRWrt (Next-gen Network Routing & Relay Wrt)

[English](README.md) | 简体中文

**NNRRWrt** 是面向 **Nokia XG-040G-MD**（Airoha AN7581）及兼容 Airoha AN7581 / AN7583 机型的光猫主路由与中继固件，紧跟最新 Linux 主线内核与 [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 维护。

## 核心特性

- **主线内核与现代网络栈**：面向最新 Linux 主线内核与 ImmortalWrt 持续跟进，默认启用 TCP BBRv3 拥塞控制、FullCone NAT、硬件加解密与原生 XDP 支持。
- **AN7581 全链路硬件卸载**：支持 Airoha PPE 硬件流卸载（含网桥与 PON 队列优先级卸载）、低延迟自适应中断合并，以及按规则跳过硬件流表的选择性卸载绕过。
- **软硬一体化 QoS 与终端限速**：在 LuCI 中统一整合 QDMA 硬件流量整形、终端 MAC 硬件双向限速与软件 SQM（CAKE / FQ-CoDel），按场景在硬件快速路径与软件队列管理间切换。
- **多形态组网与隔离能力**：支持光猫主路由、透明桥接与旁路中继三种组网模式，内置 IPTV 专口桥接隔离、双栈 OMCI/OAM 线路管理及隔离态 TR-069 虚拟沙盒。
- **光猫专属仪表盘与板级运维**：内置实时端口、光强、流量与硬件加速仪表盘、系统温控降频、物理 LED 管控、关键板级分区只读备份及设备自检工具。

## 刷机与合规提示

刷写固件前先备份原厂固件与板级校准、身份数据。不当刷写或修改 PON 配置可能导致无法启动或无法注册光路。

使用已获授权的设备与 PON 身份，遵守当地法律法规与运营商要求。请勿克隆他人设备身份或干扰运营商网络运行。

## 相关仓库

| 仓库 | 角色 | 说明 |
| --- | --- | --- |
| [`grislux55/nnrrwrt`](https://github.com/grislux55/nnrrwrt) | 主固件仓 | 构建系统、Airoha 内核补丁、机型配置与系统默认策略 |
| [`grislux55/nnrrwrt-drivers`](https://github.com/grislux55/nnrrwrt-drivers) | `nnrrwrt_drivers` | Airoha AN7581/AN7583 树外 xPON MAC 与光前端内核驱动 |
| [`grislux55/nnrrwrt-packages`](https://github.com/grislux55/nnrrwrt-packages) | `nnrrwrt_packages` | PON 协议守护进程、命令行工具、TR-069 沙盒与 LuCI 应用 |
| [`pbs05/an758x-stock2ubi`](https://github.com/pbs05/an758x-stock2ubi) | 上游工具 | 原厂闪存备份与免拆原位 UBI 迁入工具 |
| [`pbs05/uboot-an758x`](https://github.com/pbs05/uboot-an758x) | 上游引导程序 | Airoha AN758x 引导加载程序与 Web 恢复界面 |

## 支持设备

- **主目标机型**：Nokia XG-040G-MD UBI（AN7581）
- **兼容 AN7581**：Nokia XG-040G-TF UBI、FiberHome HG5382A / HG5585F（CT / CU）、Gemtek XG2010G、UnionMan UNG00A、ZNXT ZN504XG-D / ZN515XG-D、H3C HM2004-DU
- **兼容 AN7583**：Nokia XG-040G-MF

## 获取与编译

预编译固件与具体版本信息见 [GitHub Releases](https://github.com/grislux55/nnrrwrt/releases)。首次迁入 UBI 布局使用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi)，Web 恢复使用 [AN758x U-Boot](https://github.com/pbs05/uboot-an758x)。默认管理地址为 `http://192.168.1.1`（账号 `root`，初始无密码，首次登录后立即设置密码）。

```sh
# 初始化编译环境（Debian/Ubuntu）
sudo bash -c 'bash <(curl -s https://build-scripts.immortalwrt.org/init_build_environment.sh)'

git clone https://github.com/grislux55/nnrrwrt.git
cd nnrrwrt
./scripts/feeds update -a && ./scripts/apply-feed-patches.sh && ./scripts/feeds install -a

cp configs/nnrrwrt-xg040g-md.config .config
make defconfig
make -j"$(nproc)"
```

构建通用多机型镜像时，使用 `./scripts/kconfig.pl` 合并 `configs/an7581.config` 或 `configs/an7583.config` 与 `configs/release.config`。

## 致谢

- [ImmortalWrt](https://github.com/immortalwrt/immortalwrt) 与 [OpenWrt](https://openwrt.org/)
- [pbs05/ponwrt](https://github.com/pbs05/ponwrt)、[pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) 与 [pbs05/openwrt-pon-userspace](https://github.com/pbs05/openwrt-pon-userspace)
