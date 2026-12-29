# AGENTS.md

Work OS is a desktop app in Blood. One window shows projects as sprite tiles. Picking a tile opens that project's terminal or editor. It is not a game engine: sprites sit where you put them in a plain 2D scene.

Blood is early pre-alpha (0.0.26). There is no backward compatibility before 1.0, so an API can change on any `blood update`. Read the guide for the installed version instead of trusting memory.

## Read before writing Blood

- `skills/blood/SKILL.md` from https://github.com/anomalyco/blood (syntax table, CLI, pitfalls)
- `blood guide`, `blood guide ui`, `blood guide style`, `blood guide naming`, `blood guide std`
- `blood map --sig 'std.*pat*'` and `blood show --docs sym` for exact signatures

## Commands

| Do | Command |
|---|---|
| inner loop after an edit | `BLOOD_CC=$PWD/scripts/blood-cc.sh blood test` |
| memory errors, before a release | `LSAN_OPTIONS=suppressions=$PWD/scripts/asan-leaks.txt BLOOD_CC=$PWD/scripts/blood-cc.sh blood test --asan` (the file names two system libraries that keep memory until the end) |
| dead code | `blood lint --dead \| grep "  src/"` (without the filter it lists every dependency) |
| gate before finishing | `blood check` then `blood lint` |
| build a binary | `BLOOD_CC=$PWD/scripts/blood-cc.sh blood build` |
| test the updater | `scripts/update-test.sh` |
| test the guide against the code | `scripts/guide-test.sh` |
| run the app | `BLOOD_CC=$PWD/scripts/blood-cc.sh blood run <entry>` |

`blood build`, `blood test` and `blood run` need `BLOOD_CC=$PWD/scripts/blood-cc.sh` on this toolchain. Blood 0.0.26 passes `-fno-gnu-inline-asm`, and `pkg/ui` uses GNU inline asm for ELF `.deplibs` records in its Linux host. `blood check` and `blood lint` do not compile C and need no wrapper.

## Language facts that bite

- `pub` exports an item, `priv` hides it.
- There is no `let mut`. Bind `let i: u64 = 0`, then pass `f(mut x)` or `f(move x)`.
- `//` comments only. `/* */` is refused.
- There is no `as` cast. Use `x.to_u64()` and its siblings.
- One statement per line. An empty block is `{}`.
- `match` copies enum payloads.
- `Map` and `Set` are unseeded. Use `std.SecureMap` for untrusted keys.
- `blood test` exits 2 when no test matches.

## UI rules (pkg/ui)

- A `ui.StyleId` lasts one frame. Keep the `ui.Style` across frames, never the id.
- `v.on_click` does nothing on a scroll container or a text field.
- `v.canvas` draws at most 256 strokes and 128 triangles. Use `v.tris` for larger meshes.
- On desktop, only the left mouse button reaches the app.
- On Linux there is no screen reader, no horizontal scroll, and no input method under Wayland.
- The manifest needs `Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }` and the `ui.app` dep too.
- Tests run `draw` and `on` with no window, through `ui.FakeShell {}` and `ui.OutlineText {}`.
- `v.paint_rect` is group-local and only valid before the first child of an open row, col or stack.
- `v.tris` draws a local triangle mesh; use it for larger meshes than `v.canvas`.
- `v.on_input` beats root `v.key` while focused; release focus explicitly with `cmds.focus(ui.Id.none())` (Escape from the reply box does).
- `ui.app.Runner` shell callbacks re-declare the window and timers every turn; timers are keyed by name.

## Concurrency and tasks

- `std.tasks.scope_token()` must sit inside a textual `scope { ... }` block; inside a worker that means an inner scope.
- `Shared.try_with_mutex` is non-blocking and returns `Option`.
- `Env` is not shareable inside `fork`; read `HOME` before the fork and pass it in.
- `Task.cancel` cancels the worker scope, and scope exit joins, so cancel before closing the window.

## Wayland and other windows

The app cannot list, move or raise windows of other clients: Wayland gives a client no such control. Use one of these paths instead.

- Embed a terminal pane with `ui.terminal`.
- Open the project's editor as its own window with `std.sys.Process`. `run` waits for the child, `spawn_io` does not.
- The compositor chooses where a window sits.

The OpenCode desktop app (Rune) tools drive its own views. They do not call foreign windows.

## Environment (checked 2026-12-24)

- Wayland session on COSMIC. `DISPLAY=:1` (XWayland) is also set.
- `blood` 0.0.26 at `~/.blood/bin/blood` (not on PATH by default; run `export PATH="$HOME/.blood/bin:$PATH"`).
- `clang` and `clang-19` present.
- Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig dev packages present.
- `wgpu-native` v29 at `/usr/local/lib/libwgpu_native.so`, headers in `/usr/local/include/webgpu/`.
- Vulkan present (`vulkaninfo`).
- `/usr/bin/code` and `/usr/bin/vim` present; `$EDITOR` is empty.

Toolchain setup (Phase 0) is done. Ask the user before running any installer or package install.

## Project rules

- One phase at a time, in the order of PLAN.md. Its independent parts may run in parallel, each on its own branch and worktree.
- Run `BLOOD_CC=$PWD/scripts/blood-cc.sh blood test` after each change.
- Add no dependency and no abstraction nobody asked for.
