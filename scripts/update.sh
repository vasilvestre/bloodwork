#!/bin/sh
# Installs Work OS and keeps it up to date. Shipped next to the binary, which runs it in the background.
#
#   update.sh install [stable|unstable]   download, then switch to it (what `curl | sh` does)
#   update.sh fetch   [stable|unstable]   download only; prints the version when it is not the one in use
#   update.sh apply   VERSION             switch to a downloaded version
#
# Each version has its own folder, and ~/.local/bin/work-os links to the one in use, so a switch is one rename.
set -eu

base=${WORK_OS_RELEASES:-https://github.com/vasilvestre/bloodwork/releases}
root=$HOME/.local/share/work-os
link=$HOME/.local/bin/work-os

die() { echo "work-os: $*" >&2; exit 1; }

# It becomes a folder name.
valid() { case "$1" in "" | [!a-z0-9]* | *[!A-Za-z0-9.+-]*) return 1 ;; esac; }

current() { basename "$(dirname "$(readlink "$link" 2>/dev/null || echo none/none)")"; }

get() { curl -fsSL --proto '=https,file' --proto-redir '=https' --connect-timeout 20 --max-time 900 --retry 2 -o "$2" -- "$1"; }

fetch() {
    case "$1" in
        stable) url=$base/latest/download ;;
        unstable) url=$base/download/unstable ;;
        *) die "unknown channel: $1" ;;
    esac
    [ "$(uname -sm)" = "Linux x86_64" ] || die "only Linux x86_64 has builds"
    mkdir -p "$root"
    # Left by a download that was killed.
    find "$root" -maxdepth 1 -name '.new.*' -mmin +60 -exec rm -rf {} +
    tmp=$(mktemp -d "$root/.new.XXXXXX")
    trap 'rm -rf "$tmp"' EXIT
    trap 'exit 1' INT TERM
    # update.txt: the version, the SHA-256 of its archive, then the changelog.
    get "$url/update.txt" "$tmp/update.txt" || die "no $1 release could be reached"
    version=$(sed -n 1p "$tmp/update.txt")
    sum=$(sed -n 2p "$tmp/update.txt")
    valid "$version" || die "bad version in update.txt"
    [ "$version" != "$(current)" ] || return 0
    if [ ! -d "$root/$version" ]; then
        get "$url/work-os-$version-linux-x86_64.tar.gz" "$tmp/archive" || die "could not download $version"
        echo "$sum  $tmp/archive" | sha256sum -c --status || die "$version does not match its checksum"
        mkdir "$tmp/new"
        tar -xzf "$tmp/archive" -C "$tmp/new" --no-same-owner
        [ -x "$tmp/new/work-os" ] || die "$version has no program"
        sed 1,2d "$tmp/update.txt" > "$tmp/new/changelog"
        # Another window may have been faster.
        mv -T "$tmp/new" "$root/$version" 2>/dev/null || [ -d "$root/$version" ] || die "could not write to $root"
        if [ "${2:-}" = notify ] && command -v notify-send >/dev/null; then
            notify-send -a "Work OS" "Work OS $version is ready" "Press u in Work OS to see what changed." || :
        fi
    fi
    echo "$version"
}

apply() {
    valid "$1" && [ -x "$root/$1/work-os" ] || die "$1 is not downloaded"
    if [ -e "$link" ] && [ ! -L "$link" ]; then die "$link is not a link, move it away first"; fi
    old=$(current)
    mkdir -p "$(dirname "$link")"
    ln -sfn "$root/$1/work-os" "$link.new"
    mv -Tf "$link.new" "$link"
    # Keeps the previous version, to go back by hand with `apply`.
    for dir in "$root"/*/; do
        name=$(basename "$dir")
        if [ "$name" != "$1" ] && [ "$name" != "$old" ] && [ -x "$dir/work-os" ]; then rm -rf "$dir"; fi
    done
}

# In a function, so that a cut-off `curl | sh` runs nothing.
main() {
    case "${1:-install}" in
        fetch) fetch "${2:-stable}" notify ;;
        apply) apply "${2:-}" ;;
        install)
            channel=${2:-stable}
            version=$(fetch "$channel")
            [ -z "$version" ] || apply "$version"
            mkdir -p "$HOME/.config/work-os"
            echo "$channel" > "$HOME/.config/work-os/channel"
            echo "Work OS $(current) is installed: $link"
            case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "Add ~/.local/bin to your PATH to run it as work-os." ;; esac
            ;;
        *) die "unknown command: $1" ;;
    esac
}

main "$@"
