#!/usr/bin/env bash
set -euo pipefail

script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
repo_root=${script_path%/profiles/home/modules/*}

entry=${1:-}
id=${entry%%$'\t'*}
[[ "$id" =~ ^[0-9]+$ ]] || exit 0
decoded=$(mktemp --suffix=.clipboard-preview)
trap 'rm -f -- "$decoded"' EXIT
cliphist decode "$id" >"$decoded"
"$repo_root/profiles/home/modules/script-tools/scripts/preview_file.sh" "$decoded" \
	"${FZF_PREVIEW_COLUMNS:-80}" "${FZF_PREVIEW_LINES:-24}"
