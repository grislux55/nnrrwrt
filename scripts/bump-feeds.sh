#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Refresh pinned commit SHAs in feeds.conf.default from remote HEADs.
# Usage: ./scripts/bump-feeds.sh [--dry-run] [feed_name ...]

set -eu

DRY_RUN=0
TARGETS=""

for arg in "$@"; do
	case "$arg" in
		--dry-run)
			DRY_RUN=1
			;;
		-h|--help)
			printf 'Usage: %s [--dry-run] [feed_name ...]\n' "$0"
			exit 0
			;;
		-*)
			printf 'Unknown option: %s\n' "$arg" >&2
			exit 1
			;;
		*)
			TARGETS="${TARGETS:+$TARGETS }$arg"
			;;
	esac
done

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)"
FEEDS_CONF="$ROOT_DIR/feeds.conf.default"

[ -f "$FEEDS_CONF" ] || {
	printf 'ERROR: missing %s\n' "$FEEDS_CONF" >&2
	exit 1
}

want_feed() {
	wf_name="$1"
	[ -n "$TARGETS" ] || return 0
	for wf_t in $TARGETS; do
		[ "$wf_t" = "$wf_name" ] && return 0
	done
	return 1
}

is_sha40() {
	case "$1" in
		*[!0-9a-f]*) return 1 ;;
	esac
	[ "${#1}" -eq 40 ]
}

tmp_file="$(mktemp "${FEEDS_CONF}.XXXXXX")"
trap 'rm -f "$tmp_file"' EXIT

changed=0

while IFS= read -r line || [ -n "$line" ]; do
	case "$line" in
		src-git\ *|src-git\	*)
			# shellcheck disable=SC2086
			set -- $line
			kind="$1"
			name="$2"
			spec="$3"
			url="${spec%%^*}"
			old_sha=""
			case "$spec" in
				*^*) old_sha="${spec#*^}" ;;
			esac

			if want_feed "$name"; then
				new_sha="$(git ls-remote "$url" HEAD | awk 'NR==1 { print $1 }')"
				if ! is_sha40 "$new_sha"; then
					printf 'ERROR: failed to resolve 40-char HEAD SHA for %s (%s)\n' "$name" "$url" >&2
					exit 1
				fi
				if [ "$new_sha" != "$old_sha" ]; then
					printf '%s: %s -> %s\n' "$name" "${old_sha:-unpinned}" "$new_sha"
					changed=$((changed + 1))
				else
					printf '%s: %s (unchanged)\n' "$name" "$new_sha"
				fi
				printf '%s %s %s^%s\n' "$kind" "$name" "$url" "$new_sha" >> "$tmp_file"
			else
				printf '%s\n' "$line" >> "$tmp_file"
			fi
			;;
		*)
			printf '%s\n' "$line" >> "$tmp_file"
			;;
	esac
done < "$FEEDS_CONF"

if [ "$DRY_RUN" -eq 1 ]; then
	printf 'Dry run complete (%d feed(s) would change)\n' "$changed"
elif [ "$changed" -gt 0 ]; then
	mv "$tmp_file" "$FEEDS_CONF"
	trap - EXIT
	printf 'Updated %s (%d feed(s) changed)\n' "$FEEDS_CONF" "$changed"
else
	printf 'All selected feeds already up to date\n'
fi
