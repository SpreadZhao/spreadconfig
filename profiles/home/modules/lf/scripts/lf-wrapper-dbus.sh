#!/usr/bin/env bash
set -euo pipefail

case "$1" in
ShowFolders | ShowItems)
    shift
    for file in "$@"; do
        escaped=${file//\\/\\\\}
        printf -v decoded '%b' "${escaped//%/\\x}"
        footclient -a lf -T "$file" -- lf "$decoded" &
        disown
    done
    ;;
esac
