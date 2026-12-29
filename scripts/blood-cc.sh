#!/bin/sh
# Blood 0.0.26 passes -fno-gnu-inline-asm; pkg/ui 0.0.26 Linux host emits ELF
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
# With --asan, clang lists its own ignore list among the sources, and Blood refuses a file from outside the package.
case " $* " in *" -fsanitize=address"*) set -- -fno-sanitize-ignorelist "$@" ;; esac
# A release finds the wgpu library next to itself, and a local build still finds it in /usr/local/lib.
for a in "$@"; do
    if [ "$a" = -lwgpu_native ]; then exec clang-19 '-Wl,-rpath,$ORIGIN' "$@"; fi
done
exec clang-19 "$@"
