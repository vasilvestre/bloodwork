#!/bin/sh
# package.sh VERSION OUT: puts the built ./work-os in an archive, with what update.sh reads about it.
set -eu
version=$1 out=$2
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
mkdir -p "$out"
cp work-os scripts/update.sh LICENSE "${WGPU_LIB:-/usr/local/lib/libwgpu_native.so}" "$stage/"
strip --strip-unneeded "$stage/libwgpu_native.so"
archive=work-os-$version-linux-x86_64.tar.gz
tar -C "$stage" --owner=0 --group=0 -c . | gzip -9n > "$out/$archive"
{
    echo "$version"
    sha256sum "$out/$archive" | cut -d' ' -f1
    scripts/changelog.sh
} > "$out/update.txt"
