#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Apply local NNRRWrt feed patches from patches/feeds/<feed>/*.patch onto
# feeds/<feed>. Idempotent: already-applied patches are detected and skipped.

set -eu

DRY_RUN=0
for arg in "$@"; do
	case "$arg" in
		--dry-run)
			DRY_RUN=1
			;;
		-h|--help)
			printf 'Usage: %s [--dry-run]\n' "$0"
			exit 0
			;;
		*)
			printf 'Unknown argument: %s\n' "$arg" >&2
			exit 1
			;;
	esac
done

SCRIPT_DIR="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)"
PATCH_ROOT="$ROOT_DIR/patches/feeds"

[ -d "$PATCH_ROOT" ] || exit 0

applied=0
skipped=0

for feed_patch_dir in "$PATCH_ROOT"/*; do
	[ -d "$feed_patch_dir" ] || continue
	feed_name="$(basename "$feed_patch_dir")"
	feed_dir="$ROOT_DIR/feeds/$feed_name"

	if [ ! -d "$feed_dir" ]; then
		printf 'ERROR: missing feed directory %s (run ./scripts/feeds update -a first)\n' "$feed_dir" >&2
		exit 1
	fi

	for pfile in "$feed_patch_dir"/*.patch; do
		[ -f "$pfile" ] || continue
		pname="$(basename "$pfile")"

		if patch -d "$feed_dir" -p1 --batch --forward --dry-run --reverse --silent < "$pfile" >/dev/null 2>&1; then
			printf '[skip] %s/%s (already applied)\n' "$feed_name" "$pname"
			skipped=$((skipped + 1))
			continue
		fi

		if [ "$DRY_RUN" -eq 1 ]; then
			patch -d "$feed_dir" -p1 --batch --forward --fuzz=0 --dry-run --silent < "$pfile"
			printf '[ok] %s/%s (dry-run)\n' "$feed_name" "$pname"
		else
			patch -d "$feed_dir" -p1 --batch --forward --fuzz=0 --silent < "$pfile"
			printf '[apply] %s/%s\n' "$feed_name" "$pname"
		fi
		applied=$((applied + 1))
	done
done

printf 'Feed patches complete: %d applied, %d skipped\n' "$applied" "$skipped"
