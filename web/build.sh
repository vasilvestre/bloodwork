#!/usr/bin/env bash
# Rebuild the static work-os web demo into web/dist.
# Needs Blood 0.0.26 and the fetched `ui.web` package (blood pkg fetch).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
dist="$here/dist"
export PATH="$HOME/.blood/bin:$PATH"
cd "$root"
mkdir -p "$dist"

BLOOD_CC="$root/scripts/blood-cc.sh" blood build work-os --emit cdylib --target wasm32-unknown-unknown -o "$dist/surface.wasm"

pkg_path() { blood pkg info --json "$1" | sed -n 's/.*"cache_path":"\([^"]*\)".*/\1/p'; }
web_pkg="$(pkg_path ui.web)"
if [ -z "$web_pkg" ] || [ ! -d "$web_pkg/js" ]; then
    echo "ui.web js not found in the Blood cache; run: blood pkg fetch" >&2
    exit 1
fi
cp --remove-destination "$web_pkg/js/"{abi.js,trap.js,host.js,window.js,render.js,editor.js} "$dist/"
chmod 644 "$dist/render.js"
# Add the ui.engine.TriInst painter the stock render.js lacks.
cp --remove-destination "$here/tri2d.js" "$dist/tri2d.js"
if ! patch --batch --forward -d "$dist" -p0 < "$here/render.patch"; then
    echo "render.patch did not apply; rebuild against the pinned ui.web version" >&2
    exit 1
fi

ui_pkg="$(pkg_path ui)"
shader="$ui_pkg/linux/shaders.wgsl.inc"
if [ -z "$ui_pkg" ] || [ ! -f "$shader" ]; then
    echo "ui shader not found in the Blood cache; run: blood pkg fetch" >&2
    exit 1
fi
cp --remove-destination "$shader" "$dist/ui.wgsl"
cp --remove-destination "$here/index.html" "$here/demo.html" "$here/bob.svg" "$root/video/poster.png" "$root/video/work-os-github.mp4" "$dist/"
chmod 644 "$dist/"*.js "$dist/ui.wgsl" "$dist/index.html" "$dist/demo.html" "$dist/poster.png" "$dist/work-os-github.mp4"

printf 'work-os web demo: %s (%s bytes)\n' "$dist/surface.wasm" "$(wc -c < "$dist/surface.wasm" | tr -d ' ')"
