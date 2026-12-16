#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Platform packet-steering hook for Airoha AN7581/AN7583.
#
# Upstream packet-steering.uc treats airoha_eth as hardware RSS when
# airoha_accel spreads QDMA0/QDMA1 IRQs across all four CPUs and sets
# rps_cpus=0 under packet_steering=1. Normal CPU RX packets arrive on
# RX ring 0 (QDMA0 on airoha_eth.0, QDMA1 on airoha_eth.4), so steer
# each airoha_eth netdev's RPS across the CPUs other than its ring-0
# IRQ CPU.

# LuCI omits network.@globals[0].packet_steering when set to its default ('1'),
# matching packet-steering.uc where an empty argument enables steering.
packet_steering="${1:-1}"
steering_flows="$(uci -q get network.@globals[0].steering_flows 2>/dev/null || true)"

ncpus=0
for cpu_dir in /sys/devices/system/cpu/cpu[0-9]*; do
	[ -d "$cpu_dir" ] && ncpus=$((ncpus + 1))
done

if [ -w /proc/sys/net/core/rps_sock_flow_entries ]; then
	if [ "$packet_steering" != "0" ] && [ "${steering_flows:-0}" -gt 0 ] 2>/dev/null; then
		rfs_cpus="$ncpus"
		[ "$rfs_cpus" -ge 1 ] || rfs_cpus=1
		printf '%s\n' "$((steering_flows * rfs_cpus))" > /proc/sys/net/core/rps_sock_flow_entries
	else
		printf '0\n' > /proc/sys/net/core/rps_sock_flow_entries
	fi
fi

if [ -x /usr/libexec/network/packet-steering.uc ]; then
	if [ "$packet_steering" != "0" ] && [ "${steering_flows:-0}" -gt 0 ] 2>/dev/null; then
		/usr/libexec/network/packet-steering.uc -l "$steering_flows" "$packet_steering"
	else
		/usr/libexec/network/packet-steering.uc "$packet_steering"
	fi
fi

case "$packet_steering" in
	0|1|2) ;;
	*) exit 0 ;;
esac
[ "$ncpus" -gt 1 ] && [ "$ncpus" -le 30 ] || exit 0

full_mask=$(((1 << ncpus) - 1))

irq_cpu_for_name() {
	local target="$1" irq eff cpu

	[ -r /proc/interrupts ] || return 1
	irq="$(awk -v name="$target" '$NF == name { sub(/:$/, "", $1); print $1; exit }' /proc/interrupts)"
	[ -n "$irq" ] || return 1

	eff="$(cat "/proc/irq/$irq/effective_affinity_list" 2>/dev/null)"
	cpu="${eff%%[,-]*}"
	case "$cpu" in
		''|*[!0-9]*) return 1 ;;
	esac
	[ "$cpu" -lt "$ncpus" ] || return 1
	printf '%s\n' "$cpu"
}

mask_excluding_cpu() {
	local cpu="$1" mask="$full_mask"

	if [ -n "$cpu" ]; then
		mask=$((full_mask & ~(1 << cpu)))
	fi
	[ "$mask" -gt 0 ] || mask="$full_mask"
	printf '%x\n' "$mask"
}

if [ "$packet_steering" = "0" ]; then
	qdma0_mask="0"
	qdma1_mask="0"
elif [ "$packet_steering" = "2" ]; then
	qdma0_mask="$(printf '%x\n' "$full_mask")"
	qdma1_mask="$qdma0_mask"
else
	qdma0_cpu="$(irq_cpu_for_name airoha_eth.0 || true)"
	qdma1_cpu="$(irq_cpu_for_name airoha_eth.4 || true)"
	qdma0_mask="$(mask_excluding_cpu "$qdma0_cpu")"
	qdma1_mask="$(mask_excluding_cpu "$qdma1_cpu")"
fi

for netdev in /sys/class/net/*; do
	[ -d "$netdev/queues" ] || continue
	[ -L "$netdev/device/driver" ] || continue
	driver="$(readlink "$netdev/device/driver" 2>/dev/null)"
	[ "${driver##*/}" = "airoha_eth" ] || continue

	devname="${netdev##*/}"
	if [ -e "$netdev/xpon" ]; then
		rps_mask="$qdma1_mask"
	else
		case "$devname" in
			pon*|wan*) rps_mask="$qdma1_mask" ;;
			*) rps_mask="$qdma0_mask" ;;
		esac
	fi

	if [ -d "$netdev/dsa" ]; then
		# Do not run RPS/RFS on the DSA conduit before DSA tag stripping:
		# mt7530 tags shift L3/L4 headers and mis-hash/reorder TCP flows.
		for q in "$netdev"/queues/rx-*; do
			[ -w "$q/rps_cpus" ] && printf '0\n' > "$q/rps_cpus" 2>/dev/null || true
			[ -w "$q/rps_flow_cnt" ] && printf '0\n' > "$q/rps_flow_cnt" 2>/dev/null || true
		done
		for upper in "$netdev"/upper_*; do
			[ -d "$upper" ] || continue
			[ -e "$upper/phys_switch_id" ] || continue
			for q in "$upper"/queues/rx-*; do
				[ -w "$q/rps_cpus" ] && printf '%s\n' "$rps_mask" > "$q/rps_cpus" 2>/dev/null || true
				if [ -w "$q/rps_flow_cnt" ]; then
					if [ "$packet_steering" != "0" ] && [ "${steering_flows:-0}" -gt 0 ] 2>/dev/null; then
						printf '%s\n' "$steering_flows" > "$q/rps_flow_cnt" 2>/dev/null || true
					else
						printf '0\n' > "$q/rps_flow_cnt" 2>/dev/null || true
					fi
				fi
			done
		done
		continue
	fi

	for q in "$netdev"/queues/rx-*; do
		[ -w "$q/rps_cpus" ] && printf '%s\n' "$rps_mask" > "$q/rps_cpus" 2>/dev/null || true
		if [ "$packet_steering" = "0" ] && [ -w "$q/rps_flow_cnt" ]; then
			printf '0\n' > "$q/rps_flow_cnt" 2>/dev/null || true
		fi
	done
done
