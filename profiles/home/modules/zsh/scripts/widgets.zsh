lfcd() {
    local start_dir last_dir
    start_dir=${PWD//\\/\\\\}
    start_dir=${start_dir//\"/\\\"}
    last_dir=$(command lf -print-last-dir -command "map q :cd \"$start_dir\"; quit" "$@") || return
    if [[ -n $last_dir && $last_dir != "$PWD" ]]; then
        builtin cd -- "$last_dir"
    fi
}

function vi-yank-wlclip {
    zle vi-yank
    print -rn -- "$CUTBUFFER" | wl-copy --type 'text/plain;charset=utf-8'
}

zle -N vi-yank-wlclip
bindkey -M vicmd 'y' vi-yank-wlclip
