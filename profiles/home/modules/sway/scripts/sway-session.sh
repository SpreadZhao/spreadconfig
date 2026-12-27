#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == --startup ]]; then
	export DISPLAY="${DISPLAY:-:0}"
	read -r -a import_variables <<<"$SWAY_IMPORT_VARIABLES"
	systemctl --user import-environment "${import_variables[@]}" || true
	dbus-update-activation-environment --systemd "${import_variables[@]}" || true
	systemctl --user start sway-session.target || true
	swaymsg "output * power on" >/dev/null 2>&1 || true
	exit 0
fi

session_vars="$SWAY_SESSION_PROFILE/etc/profile.d/hm-session-vars.sh"
if [[ -f "$session_vars" ]]; then
	# Home Manager appends to environment variables that may be unset at login.
	set +u
	# shellcheck source=/dev/null
	source "$session_vars"
	set -u
fi

compositor_pid=
# shellcheck disable=SC2329 # Invoked by the EXIT trap.
cleanup() {
	systemctl --user stop sway-session.target graphical-session.target || true
	if [[ -n "$compositor_pid" ]]; then
		kill "$compositor_pid" 2>/dev/null || true
		wait "$compositor_pid" 2>/dev/null || true
	fi
	systemctl --user unset-environment WAYLAND_DISPLAY DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP XDG_SESSION_TYPE XDG_SESSION_DESKTOP || true
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
trap 'exit 129' HUP

sway "$@" &
compositor_pid=$!
if wait "$compositor_pid"; then
	result=0
else
	result=$?
fi
compositor_pid=
exit "$result"
