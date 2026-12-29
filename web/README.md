# Work OS web demo

A static browser demo of Work OS: the real office drawing code (`app.draw_ui` and the rest of
`src/`) runs as WebAssembly behind Blood's reusable `ui.web` browser host, fed by fixture data
instead of your disk and real agents.

Online at <https://vasilvestre.dev/bloodwork/> (intro) and
<https://vasilvestre.dev/bloodwork/demo.html> (demo): `.github/workflows/pages.yml` rebuilds and
publishes it on every push to `main`.

## Files

- `web/index.html`: intro landing page. Headline, short lead, install and demo links, and
  the promo video. It loads no scripts or WebAssembly.
- `web/demo.html`: the browser demo itself, with the shared header and a link back to the intro.
  It loads `host.js` and `surface.wasm`.
- `web/build.sh`: builds `web/dist` from the worktree. Needs Blood 0.0.26 and the fetched
  `ui.web` package (`blood pkg fetch` if the Blood cache is empty).
- `web/tri2d.js`, `web/render.patch`: triangle painter and patch for `ui.web`'s `render.js`.
- `web/bob.svg`: shared logo and favicon.
- `video/poster.png`, `video/work-os-github.mp4`: intro video poster and the under 10 MB copy.
- `web/dist/`: build output, ignored by git. Holds both pages, the copied JS, `ui.wgsl`,
  `surface.wasm`, `bob.svg`, `poster.png` and `work-os-github.mp4`.

## Limits

Work OS is a desktop app first. The demo is a preview, not a second target.

- **Use the mouse.** `ui.web` 0.0.26 passes only plain characters, `Enter` and `Esc` to the app. The
  arrow keys, `Tab`, `Home`, `End`, `Backspace` outside a text field, and every `Ctrl` shortcut
  (`Ctrl+K` search included) never reach it. `PageUp` and `PageDown` scroll instead of changing office.
- Files cannot be added to a reply: the `+ file` button only says so.
- Nothing is real: see [What is fake](#what-is-fake).
- Colour gradients are flattened: see [Rendering](#rendering).
- The build patches `render.js` from `ui.web` 0.0.26, so a Blood update can break it.

## Serve it locally

```sh
python3 -m http.server -d web/dist 8000
```

Then open <http://localhost:8000> for the intro and <http://localhost:8000/demo.html> for the
demo. The folder `web/dist` is self-contained: upload it to any static host. Every path is
relative, so a subfolder works too.

## Rebuild it

```sh
web/build.sh
```

`web/build.sh` builds the package as a `wasm32-unknown-unknown` cdylib (`web/dist/surface.wasm`),
then copies `ui.web`'s browser host JS, the `ui` WebGPU shader (`ui.wgsl`), both pages
(`web/index.html`, `web/demo.html`), `web/bob.svg` and `web/office.png` into `web/dist`. It also
copies `web/tri2d.js` and applies `web/render.patch` to the copied `render.js`: stock `ui.web`
0.0.26 never reads `frame.tris`, so `web/tri2d.js` adds a Canvas 2D painter for the `TriInst`
mesh and the patch places it, band by band, between each band's quads and text runs (the same
order the engine uses). The patch is applied to `web/dist/render.js` only, never to the Blood
package cache; the build fails if it no longer applies. It needs Blood 0.0.26 (`~/.blood/bin`) and
the fetched `ui.web` package (`blood pkg fetch` if the cache is empty). `web/dist` is ignored by git; the
script recreates it from scratch.

## What is fake

- Project names are real: the repositories of <https://vasilvestre.dev/projects> and the submodules of
  `not-oh-my-opencode`, listed by hand in `src/demo.blood`. Everything they seem to do is invented.
- Offices, agents, sessions (busy/waiting/idle, says/thinks, a pending permission
  request) and the discussion logs come from `demo_state()` / `demo_talk_for()` in
  `src/demo.blood`.
- A reply typed in the discussion stays in the browser and adds one canned agent bubble.
  Allow once / reject clear the fixture request and show a demo status.
- No discovery, workers, `$HOME` files, editor launch, music or updater run. Settings and the
  world picker are local to the page and reset on reload.

## Rendering

- The triangle painter draws the real office, map, furniture and agents from `frame.tris` in
  both host backends: the Canvas 2D fallback and the WebGPU host path (which composites its
  quads onto the same 2D canvas as text runs, so the same band-ordered painter runs there too).
- `web/tri2d.js` decodes each 64-byte `TriInst` (positions, f16x4 premultiplied linear inks,
  clip slot, overlay bit and draw band), converts the linear inks to sRGB, caches repeated
  flat colours and batches consecutive same-colour fills. Per-triangle gradients are flattened
  to the average of the three vertex inks; clip slots are supported (rounded clips included).
- The host logs the triangle count and 2D draw time when it changes, via
  `console.log('[work-os web] ...')`; `globalThis.__workOsTriStats` keeps the latest frame's
  numbers.

## How it is wired

- `src/demo.blood` adds `open_surface`/`step_surface`/`edit_surface`/`close_surface` and the
  `read_surface_*` exports that `pkg/ui/web/js/window.js` expects, over a `ui.WebSurface<Msg>`.
- `draw_ui` from `src/view.blood` is called unchanged; `demo_on` routes messages through the
  app's own `apply`/`update` for navigation, offices, worlds, settings and the discussion.
- The desktop entry `app.main` and its runtime are untouched; the package manifest only gains
  the `ui.web` dependency and the FFI export symbol list.
