#!/usr/bin/env bash

# Resolve the shared file even when sourced through an installed link.
spreadconfig_context_file=$(readlink -f "${BASH_SOURCE[0]}") || return 1
SPREADCONFIG_SOURCE_ROOT=${spreadconfig_context_file%/scripts/config/host_context.sh}

# Explicit build overrides take precedence over Home Manager defaults.
spreadconfig_context_file="${XDG_CONFIG_HOME:-$HOME/.config}/spreadconfig/host.sh"
if [[ -r "$spreadconfig_context_file" ]]; then
	# shellcheck source=/dev/null
	source "$spreadconfig_context_file" || return 1
fi
unset spreadconfig_context_file

: "${SPREADCONFIG_AGENTS_PROFILE:=${XDG_STATE_HOME:-$HOME/.local/state}/spreadconfig/profiles/agents}"

spreadconfig_resolve_host() {
	SPREADCONFIG_TARGET_HOST="${SPREADCONFIG_HOST:-${SPREADCONFIG_CONFIGURED_HOST:-}}"
	if [[ -z "$SPREADCONFIG_TARGET_HOST" ]]; then
		SPREADCONFIG_TARGET_HOST=$(hostname -s) || return 1
	fi
	if [[ ! "$SPREADCONFIG_TARGET_HOST" =~ ^[a-zA-Z0-9][a-zA-Z0-9._-]*$ ]] ||
		[[ ! -f "$flake_dir/hosts/$SPREADCONFIG_TARGET_HOST/host.nix" ]]; then
		printf 'spreadconfig: unknown host %s in %s (expected hosts/<host>/host.nix)\n' \
			"$SPREADCONFIG_TARGET_HOST" "$flake_dir" >&2
		return 1
	fi
}

spreadconfig_parse_target() {
	local system_default=$1 arg
	shift
	profile=
	action=
	for arg in "$@"; do
		case "$arg" in
		system | agents)
			[[ -z $profile ]] || {
				echo "${0##*/}: duplicate profile" >&2
				return 1
			}
			profile=$arg
			;;
		switch | boot | build)
			[[ -z $action ]] || {
				echo "${0##*/}: duplicate action" >&2
				return 1
			}
			action=$arg
			;;
		*)
			echo "Usage: ${0##*/} [system|agents] [switch|boot|build]" >&2
			return 1
			;;
		esac
	done

	SPREADCONFIG_TARGET_REPO="${SPREADCONFIG_REPO:-${SPREADCONFIG_CONFIGURED_REPO:-$SPREADCONFIG_SOURCE_ROOT}}"
	SPREADCONFIG_TARGET_REPO=$(cd "$SPREADCONFIG_TARGET_REPO" && pwd -P) || return 1
	profile=${profile:-system}
	if [[ $profile == agents ]]; then
		flake_dir=$SPREADCONFIG_TARGET_REPO/profiles/agents
		action=${action:-switch}
		if [[ $action == boot ]]; then
			echo "${0##*/}: boot requires the system profile" >&2
			return 1
		fi
	else
		flake_dir=$SPREADCONFIG_TARGET_REPO
		action=${action:-$system_default}
	fi
}

spreadconfig_validate_retry() {
	if [[ ! $1 =~ ^[1-9][0-9]*$ || ! $2 =~ ^[0-9]+([.][0-9]+)?$ ]]; then
		printf '%s: NIX_RETRY_ATTEMPTS must be a positive integer and NIX_RETRY_DELAY a non-negative number\n' "${0##*/}" >&2
		return 1
	fi
}
