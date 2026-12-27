#!/usr/bin/env bash
set -euo pipefail

host_conf="${XDG_CONFIG_HOME:-$HOME/.config}/sway/host.conf"

reflow_outputs() {
	local outputs_json cfg_json cmd
	outputs_json="$(swaymsg -t get_outputs --raw)"

	if [[ -r "$host_conf" ]]; then
		cfg_json="$(awk '
			/^[[:space:]]*output[[:space:]]+/ {
				name = $2
				gsub(/^"|"$/, "", name)
				for (i = 3; i <= NF; i++) {
					if ($i == "pos" || $i == "position") {
						if (i + 1 <= NF && index($(i + 1), ",") > 0) {
							split($(i + 1), xy, ",")
							printf "%s\t%s\t%s\n", name, xy[1], xy[2]
						} else if (i + 2 <= NF) {
							printf "%s\t%s\t%s\n", name, $(i + 1), $(i + 2)
						}
						break
					}
				}
			}
		' "$host_conf" | jq -Rn '
			reduce inputs as $line ({};
				($line | split("\t")) as $f
				| if ($f | length) == 3 then
					(($f[1] | tonumber?) as $x | ($f[2] | tonumber?) as $y
					| if ($x != null and $y != null) then .[$f[0]] = {x: $x, y: $y} else . end)
				  else . end
			)
		')"
	else
		cfg_json='{}'
	fi

	cmd="$(jq -r --argjson cfg "$cfg_json" '
		[.[] | select(.active)] as $active
		| if ($active | length) == 0 or ($active | any(.rect.width <= 0)) then
			empty
		  elif ($active | length) == 1 then
			if $active[0].rect.x == 0 and $active[0].rect.y == 0 then
				empty
			else
				"output \"\($active[0].name)\" pos 0 0"
			end
		  else
			($active | sort_by([($cfg[.name].x // 999999), .rect.x, .name]))
			| reduce .[] as $o ({x: 0, plan: []};
				(($cfg[$o.name].y // $o.rect.y) | floor) as $y
				| {
					x: (.x + ($o.rect.width | floor)),
					plan: (.plan + [{
						name: $o.name,
						x: .x,
						y: $y,
						changed: (.x != $o.rect.x or $y != $o.rect.y)
					}])
				  }
			  )
			| if (.plan | any(.changed)) then
				.plan | map("output \"\(.name)\" pos \(.x) \(.y)") | join("; ")
			  else
				empty
			  end
		  end
	' <<<"$outputs_json")"

	if [[ -n "$cmd" ]]; then
		swaymsg -- "$cmd" >/dev/null
	fi
}

if [[ "${1:-}" == --ensure ]]; then
	# Wait past Sway's reload modeset delay so get_outputs reflects host.conf.
	sleep 0.1
	outputs_json="$(swaymsg -t get_outputs --raw)"
	on_count="$(jq '[.[] | select(.active)] | length' <<<"$outputs_json")"
	if [[ "$on_count" -eq 0 ]]; then
		swaymsg -- "output * enable" >/dev/null
	fi
	reflow_outputs
	exit 0
fi

outputs_json="$(swaymsg -t get_outputs --raw)"
on_count="$(jq '[.[] | select(.active)] | length' <<<"$outputs_json")"

menu="$(jq -r '
	.[]
	| "\(.name)|\(if .active then "on" else "off" end)|\(.make // "Unknown") \(.model // "Unknown")"
' <<<"$outputs_json")"
[[ -z "$menu" ]] && exit 0

selected="$(fuzzel --dmenu --only-match --prompt "Toggle output: " <<<"$menu" || true)"
[[ -z "$selected" ]] && exit 0

IFS="|" read -r output state _ <<<"$selected"
[[ -n "$output" ]] || exit 1

case "$state" in
on)
	if [[ "$on_count" -le 1 ]]; then
		notify-send --app-name "Monitor" "Cannot disable the only active display" "$output"
		exit 0
	fi
	swaymsg -- "output \"$output\" disable" >/dev/null
	;;
off)
	swaymsg -- "output \"$output\" enable" >/dev/null
	;;
*)
	exit 1
	;;
esac

reflow_outputs
