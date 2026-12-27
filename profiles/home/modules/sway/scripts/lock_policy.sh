#!/usr/bin/env bash
set -euo pipefail

blank_label="Turn off displays after 10 minutes (lock 5 seconds later)"
keep_on_label="Keep displays on while unlocked"
policy_file="${XDG_CONFIG_HOME:-$HOME/.config}/swayidle/desktop-idle-disabled"
current="10m"
if [[ -e "$policy_file" ]]; then
	current="off"
fi

choice="$(
	printf '%s\n%s\n' "$blank_label" "$keep_on_label" |
		fuzzel --dmenu --prompt "Desktop screen timeout ($current): " || true
)"

case "$choice" in
"$blank_label")
	rm -f "$policy_file"
	notify-send --app-name "Screen Timeout" "$blank_label"
	;;
"$keep_on_label")
	mkdir -p "$(dirname "$policy_file")"
	touch "$policy_file"
	notify-send --app-name "Screen Timeout" "$keep_on_label"
	;;
"")
	exit 0
	;;
*)
	notify-send --app-name "Screen Timeout" "Unknown option" "$choice"
	exit 1
	;;
esac
