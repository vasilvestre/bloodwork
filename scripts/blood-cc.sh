#!/bin/sh
# Blood 0.0.22 passes -fno-gnu-inline-asm; pkg/ui 0.0.22 Linux host emits ELF
# .deplibs records with inline asm. Strip that one flag so the ui package builds.
n=$#
i=0
while [ "$i" -lt "$n" ]; do
    a="$1"
    shift
    case "$a" in
        -fno-gnu-inline-asm) ;;
        *) set -- "$@" "$a" ;;
    esac
    i=$((i + 1))
done
exec clang-19 "$@"
