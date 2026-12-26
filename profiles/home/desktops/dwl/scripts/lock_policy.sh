#!/usr/bin/env bash
set -euo pipefail

blank_label="Turn off displays after 10 minutes (lock 5 seconds later)"
keep_on_label="Keep displays on while unlocked"
policy_dir="${XDG_CONFIG_HOME:-$HOME/.config}/swayidle"

choice="$(
    printf '%s\n%s\n' "$blank_label" "$keep_on_label" |
        fuzzel --dmenu --prompt "Desktop screen timeout: "
)"

case "$choice" in
"$blank_label")
    rm -f "$policy_dir/desktop-idle-disabled"
    notify-send --app-name "Screen Timeout" "$blank_label"
    ;;
"$keep_on_label")
    mkdir -p "$policy_dir"
    touch "$policy_dir/desktop-idle-disabled"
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
