#!/usr/bin/env bash
set -euo pipefail

script_path=$(readlink -f -- "${BASH_SOURCE[0]}")
repo_root=${script_path%/profiles/home/desktops/*}
temporary_image=""
freeze_pid=""

stop_freeze() {
	if [[ -n "$freeze_pid" ]]; then
		kill "$freeze_pid" 2>/dev/null || true
		wait "$freeze_pid" 2>/dev/null || true
		freeze_pid=""
	fi
}
cleanup() {
	stop_freeze
	[[ -z "$temporary_image" ]] || rm -f -- "$temporary_image"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

temporary_image=$(mktemp --suffix=.png)
prefix=Screenshot
case "${1:-}" in
"")
	# Only the post-freeze hook writes to the readiness pipe.
	exec {ready_fd}< <(exec wayfreeze --hide-cursor --after-freeze-cmd 'echo ready >&3' 3>&1 >&2)
	freeze_pid=$!
	if ! IFS= read -r -u "$ready_fd" _; then
		notify-send --app-name screenshot 'Could not freeze the screen'
		exit 1
	fi
	exec {ready_fd}<&-
	if ! geometry=$(slurp -d -b '#000000aa' -c '#ffffff'); then
		exit 0
	fi
	[[ -n "$geometry" ]] || exit 0
	grim -g "$geometry" "$temporary_image"
	stop_freeze
	;;
-o)
	if ! output=$(slurp -o -r -f '%o'); then
		exit 0
	fi
	[[ -n "$output" ]] || exit 0
	grim -o "$output" "$temporary_image"
	prefix="Screenshot_$output"
	;;
-w)
	windows=$(swaymsg -t get_tree | jq '[
		.. | select((.type? == "con" or .type? == "floating_con") and .visible? == true and .pid? != null)
		| {
			title: (.name // ""),
			app_id: (.app_id // .window_properties.class // ""),
			geometry: "\(.rect.x),\(.rect.y) \(.rect.width)x\(.rect.height)"
		}
	]')
	count=$(jq 'length' <<<"$windows")
	((count > 0)) || exit 0
	if ! selected_index=$(jq -r '.[] | "\(.title) [\(.app_id)]" | gsub("[\n\r\t]"; " ")' <<<"$windows" |
		fuzzel --dmenu --index --prompt 'Capture window: ' --cache /dev/null); then
		exit 0
	fi
	[[ "$selected_index" =~ ^[0-9]+$ ]] || exit 0
	geometry=$(jq -r --argjson index "$selected_index" '.[$index].geometry // empty' <<<"$windows")
	[[ -n "$geometry" ]] || exit 0
	grim -g "$geometry" "$temporary_image"
	;;
*)
	printf 'Usage: screenshot.sh [-o|-w]\n' >&2
	exit 2
	;;
esac

"$repo_root/profiles/home/modules/script-tools/scripts/image_action_menu.sh" "$temporary_image" "$prefix"
