#!/usr/bin/env bash

case "$1" in
ShowFolders | ShowItems | ShowItemProperties)
    shift
    for file in "$@"; do
        escaped=${file//\\/\\\\}
        printf -v decoded '%b' "${escaped//%/\\x}"
        footclient -a lf -T "$file" -- lf "$decoded" &
        disown
    done
    ;;
esac
