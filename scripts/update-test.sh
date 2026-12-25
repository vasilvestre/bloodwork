#!/bin/sh
# Runs update.sh against made-up releases in a temporary home.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" WORK_OS_RELEASES="file://$tmp/releases" PATH="$tmp/bin:$PATH"
mkdir -p "$HOME" "$tmp/bin"
# No real notification from a test.
printf '#!/bin/sh\n' > "$tmp/bin/notify-send"
chmod +x "$tmp/bin/notify-send"
fail() { echo "FAIL: $*" >&2; exit 1; }
release() { # folder version
    mkdir -p "$tmp/releases/$1" "$tmp/stage"
    printf '#!/bin/sh\necho %s\n' "$2" > "$tmp/stage/work-os"
    chmod +x "$tmp/stage/work-os"
    a=$tmp/releases/$1/work-os-$2-linux-x86_64.tar.gz
    tar -C "$tmp/stage" -czf "$a" .
    printf '%s\n%s\n- A change\n' "$2" "$(sha256sum "$a" | cut -d' ' -f1)" > "$tmp/releases/$1/update.txt"
}
up() { sh "$here/update.sh" "$@"; }
app=$HOME/.local/bin/work-os
root=$HOME/.local/share/work-os

if up install stable 2>/dev/null; then fail "installed from nothing"; fi
release latest/download v1.0.0
up install stable >/dev/null
[ "$("$app")" = v1.0.0 ] || fail install
[ "$(cat "$HOME/.config/work-os/channel")" = stable ] || fail channel
[ -z "$(up fetch stable)" ] || fail "offered the version in use"

release latest/download v1.1.0
[ "$(up fetch stable)" = v1.1.0 ] || fail fetch
[ "$("$app")" = v1.0.0 ] || fail "switched before being asked"
[ "$(cat "$root/v1.1.0/changelog")" = "- A change" ] || fail changelog
up apply v1.1.0
[ "$("$app")" = v1.1.0 ] || fail apply

release download/unstable dev-7-abc1234
sed -i 2s/./0/g "$tmp/releases/download/unstable/update.txt"
if up fetch unstable 2>/dev/null; then fail "accepted a bad checksum"; fi
[ ! -e "$root/dev-7-abc1234" ] || fail "kept a bad archive"
release download/unstable ../../evil 2>/dev/null || :
printf '../evil\n0\n' > "$tmp/releases/download/unstable/update.txt"
if up fetch unstable 2>/dev/null; then fail "accepted a path as a version"; fi
release download/unstable dev-8-abc1234
up apply "$(up fetch unstable)"
[ "$("$app")" = dev-8-abc1234 ] || fail unstable
[ ! -e "$root/v1.0.0" ] && [ -e "$root/v1.1.0" ] || fail "should keep one previous version"
[ -z "$(find "$root" -name '.new.*')" ] || fail "left a temporary folder"

rm "$app"; echo mine > "$app"
if up apply v1.1.0 2>/dev/null; then fail "overwrote a file of the user"; fi
echo "ok: update.sh"
