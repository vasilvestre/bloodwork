#!/usr/bin/env bash
# Rebuild the static work-os web demo into web/dist.
# Needs Blood 0.0.22 and the fetched `ui.web` package (blood pkg fetch).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/.." && pwd)"
dist="$here/dist"
export PATH="$HOME/.blood/bin:$PATH"
cd "$root"
mkdir -p "$dist"

BLOOD_CC="$root/scripts/blood-cc.sh" blood build work-os --emit cdylib --target wasm32-unknown-unknown -o "$dist/surface.wasm"

web_js="$(find "$root/.blood/pkgs" -maxdepth 3 -path '*/js/host.js' | head -n 1)"
if [ -z "$web_js" ]; then
    echo "ui.web js not found under .blood/pkgs; run: blood pkg fetch" >&2
    exit 1
fi
web_pkg="$(dirname "$(dirname "$web_js")")"
cp --remove-destination "$web_pkg/js/"{abi.js,trap.js,host.js,window.js,render.js,editor.js} "$dist/"
chmod 644 "$dist/render.js"
# Add the ui.engine.TriInst painter the stock render.js lacks.
cp --remove-destination "$here/tri2d.js" "$dist/tri2d.js"
if ! patch --batch --forward -d "$dist" -p0 < "$here/render.patch"; then
    echo "render.patch did not apply; rebuild against the pinned ui.web version" >&2
    exit 1
fi

shader="$(find "$root/.blood/pkgs" -maxdepth 3 -path '*/linux/shaders.wgsl.inc' | head -n 1)"
if [ -z "$shader" ]; then
    echo "ui shader not found under .blood/pkgs; run: blood pkg fetch" >&2
    exit 1
fi
cp --remove-destination "$shader" "$dist/ui.wgsl"
cp --remove-destination "$here/index.html" "$here/demo.html" "$here/bob.svg" "$root/video/poster.png" "$root/video/work-os-github.mp4" "$dist/"
chmod 644 "$dist/"*.js "$dist/ui.wgsl" "$dist/index.html" "$dist/demo.html" "$dist/poster.png" "$dist/work-os-github.mp4"

printf 'work-os web demo: %s (%s bytes)\n' "$dist/surface.wasm" "$(wc -c < "$dist/surface.wasm" | tr -d ' ')"
