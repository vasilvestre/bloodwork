#!/bin/sh
# Checks that docs/guide.md still matches the code.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/.." && pwd)
fail() { echo "FAIL: $*" >&2; exit 1; }

# GitHub's heading anchor: lowercase, no punctuation but hyphen and underscore, spaces to hyphens.
slug() { printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[`]//g; s/[^a-z0-9 _-]//g; s/ /-/g'; }

for md in "$root/README.md" "$root/docs/guide.md"; do
    dir=$(dirname "$md")
    links=$(grep -oE '\]\([^)]+\)' "$md" || :)
    for link in $links; do
        target=$(printf '%s' "$link" | sed 's/^](//; s/)$//')
        case "$target" in http://*|https://*|mailto:*) continue ;; esac
        path=${target%%#*}
        anchor=
        case "$target" in *'#'*) anchor=${target#*#} ;; esac
        if [ -n "$path" ]; then
            target_file="$dir/$path"
            [ -f "$target_file" ] || fail "$md: link to missing file $target"
        else
            target_file="$md"
        fi
        if [ -n "$anchor" ]; then
            sed -n 's/^#\{1,6\} //p' "$target_file" | while IFS= read -r heading; do slug "$heading"; done |
                grep -qxF "$anchor" || fail "$md: link to missing anchor $target"
        fi
    done
done

# Built-in world names: every world's Words.name, in the guide's picker list.
src_names=$(for f in "$root"/src/world*.blood; do
    case "$f" in *_tests.blood) continue ;; esac
    sed -n 's/.*name: "\([^"]*\)".*/\1/p' "$f"
done)
worlds_len=$(sed -n 's/^const WORLDS: \[World; \([0-9][0-9]*\)\].*/\1/p' "$root/src/world.blood")
[ -n "$worlds_len" ] || fail "src/world.blood: WORLDS not found"
[ "$(printf '%s\n' "$src_names" | grep -c .)" -eq "$worlds_len" ] ||
    fail "src/world.blood: WORLDS has $worlds_len entries, found $(printf '%s\n' "$src_names" | grep -c .) world names"
guide_list=$(sed -n 's/.*opens the picker: \(.*\), where .*/\1/p' "$root/docs/guide.md")
[ -n "$guide_list" ] || fail "docs/guide.md: world picker list not found"
guide_names=$(printf '%s\n' "$guide_list" | tr ',' '\n' | sed 's/^ *//; s/ *$//; s/^and //; s/^the //')
if [ "$(printf '%s\n' "$src_names" | sort)" != "$(printf '%s\n' "$guide_names" | sort)" ]; then
    fail "docs/guide.md world names do not match src/world.blood WORLDS:
  guide: $(printf '%s' "$guide_list" | tr '\n' ' ')
  source: $(printf '%s' "$src_names" | tr '\n' ' ')"
fi

# Config file names in the guide's Files table: every .config/work-os path in src.
guide_files=$(awk '
/^## Files$/ { in_files = 1; next }
/^## / { in_files = 0 }
in_files && /^\|/ {
    line = $0
    sub(/^\|/, "", line)
    sub(/\|.*/, "", line)
    gsub(/`/, "", line)
    sub(/^[ \t]+/, "", line)
    sub(/[ \t]+$/, "", line)
    sub(/^\[/, "", line)
    sub(/\].*$/, "", line)
    sub(/\/$/, "", line)
    if (line == "" || line == "File" || line ~ /^-+$/) next
    print line
}' "$root/docs/guide.md")
src_files=$(for f in "$root"/src/*.blood; do
    case "$f" in *_tests.blood) continue ;; esac
    grep -oE '"\.config/work-os/[^"]+"' "$f" || :
done | sed 's|.*/||; s|"$||')
if [ "$(printf '%s\n' "$guide_files" | sort -u)" != "$(printf '%s\n' "$src_files" | sort -u)" ]; then
    fail "docs/guide.md Files table does not match the config file constants in src:
  guide: $(printf '%s' "$guide_files" | tr '\n' ' ')
  source: $(printf '%s' "$src_files" | tr '\n' ' ')"
fi

echo "ok: guide"
