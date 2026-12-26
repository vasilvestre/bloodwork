# PLAN.md

Goal: one Blood window that shows projects as sprite tiles. Picking a tile opens its terminal or editor.

## Constraints

- Blood 0.0.22, pre-alpha. Assume no API stability.
- No game engine. A scene is hand-placed sprites with springs for motion.
- One window.
- 2D first. Isometric is only a projection of floor positions, with no depth buffer.

## Phase 0: toolchain proof

- Install Blood with the installer. It puts `blood` and its std-store in `~/.blood`.
- Install the Linux deps: Clang 19, a Vulkan driver (present), wgpu-native v29, and the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig.
- Acceptance: a window opens with `blood run`. A headless frame renders to PNG with `--headless-render out.png --frames 2`.
- Without the renderer the window returns 2. In that case, stop, report, and fall back to headless tests only.

## Phase 1: spike, three tiles

- `package.blood` with the `ui` dependency.
- `State { projects, selected }`.
- `draw`: a row of three tiles, each one a procedural shape (no image asset).
- Click and keys 1..3 change `selected`.
- Acceptance: `blood run` opens the window and selection changes. A `FakeShell` test covers click and key.

## Phase 2: projects from disk

- Read the project list from a config file, or scan one directory, with `std.sys.Fs`.
- Each project has a name and a path. Handle an empty list.
- Acceptance: test under `provide { std.sys.MemFs }`. The window lists real directories.

## Phase 3: actions

- Enter on the selected tile opens its project, with or without a live session: it spawns `$EDITOR` (falling back to `code`) with `std.sys.Process.spawn_io`; the terminal pane can also start with `ui.terminal`.
- Acceptance: one action works end to end. Test the state change headless.

## Phase 4: characters and motion

- Sprites move with `v.spring` and `cmds.animate`. A character walks to the selected tile.
- The office is one isometric triangle mesh (`office_mesh` drawn by `v.tris`): `scene.blood` places, `room.blood` draws furniture, `people.blood` draws characters.
- Acceptance: the animation shows, and the frame cost stays flat under `blood profile`.
- Out of scope: collision, tilemap, physics.

## Phase 5: themes and polish

- `ui.Theme` dark and light, one custom palette, shared size constants for procedural shapes.

## Phase 6: sessions as people

- One NPC per live session from opencode and claude, placed on its project tile and spread across desk slots above the label when several share a tile.
- A session that needs the user walks from its desk spot to an ordered, non-overlapping queue at the bottom centre, wrapping rows when the queue is wider than the stack; busy and calm sessions look different.
- The focused session shows its last assistant text and reasoning as one truncated line near the hint; the question text comes from pending permission or form data.
- The window runs on `ui.app.Runner`; each shell turn re-declares the window and a `Shell.every("poll", ...)` two second timer starting when the window opens. `r`, selecting a tile and the poll read the background worker's snapshot, so a refresh can be up to the poll interval plus discovery latency old.
- The focused session has a reply box: Enter sends, opencode pending forms are answered, opencode pending permissions use `n` reject, and `y` allow once only for `read` and `external_directory` requests drawn whole in the footer (other requests can hide what they do, so they are allowed in their terminal), opencode sessions take a prompt post, and an open claude session, interactive or background, gets the message through its inbox socket (`messagingSocketPath` in `~/.claude/sessions`), because `claude --bg --resume` on a running session answers in a copy; a stopped background session still resumes that way, and a status line reports the result. A draft is bound to the focused session and clears when focus moves; a claude background draft starting with `-` is refused. Enter with an empty draft always opens the editor, also from the reply box and also when a session is live.
- Limits: click the reply box to focus typing, and Escape clears the draft and releases that focus; a session cwd maps to the deepest matching project path and is ignored when none matches; failures of either agent CLI are skipped without trapping; discovery stops early on cancel before each agent call; a claude reply only reports that the inbox took it or that the resume started, a message from the inbox never counts as the user's approval, and a resume needs a workspace trusted in `~/.claude.json`; at most 8 distinct desk slots per project, so a 9th calm session falls back to slot 0.

The UI runs on `ui.app.Runner` with a `Shell.every("poll", ...)` timer re-declared each shell turn and starting when the window opens; session discovery runs off the UI thread in a `scope` fork worker with `PoolTasks` and a `Shared<Mutex<Board>>` snapshot. The scene is pixel art: `v.paint_rect` sprites and `v.tris` floors, desks and screens. NPCs stay clear of the project label across distinct desk slots, opencode and claude use distinct colours, and waiting agents queue in order at the bottom centre, wrapping rows when needed. The window size comes from the project count (`window_size`), with 7 projects at 560x320.

## Phase 7: offices and staff

- `survey` turns each folder holding two or more repositories, or a repository holding two or more, into an office. `State.roster` and `State.crew` hold everything; `State.projects` and `State.sessions` hold the current office only, renumbered from 0 by `arrange`.
- `employed` decides who has a desk: a live session, an unsent draft, a line in the config file, or activity in the last `idle-days` days. Firing wins over all but a live session, a draft, and activity newer than the firing.
- Activity is the newest of the git reflog, the Claude Code transcripts and the opencode session list. It never goes back when one source fails.
- Limits: sessions outside the known projects are not shown, and repositories deeper than the survey looks are missed.

## Phase 8: worlds and music

- [x] Six worlds and the plain office; `w` picks one, saved in `~/.config/work-os/world`.
- [x] Multiverse: one world per office, portals for doors.
- [x] Quiet generated loops, off by default; `m` toggles, saved in `~/.config/work-os/music`.
- [x] Replies and permission answers are sent by a worker, so a slow agent never freezes the window.
- [x] Thought bubbles (`thoughts.blood`), one at a time. Built-in jokes, or written once a day by claude or opencode if the settings ask for it, saved in `~/.config/work-os/thoughts` and cached in `~/.cache/work-os`.
- [ ] Watch the animations and hear the loops in a real session for a day.

## Phase 9: one floor

- [x] The map is the main screen when there are several offices. Rooms stay as they are, and the camera zooms into one (`State.floor`, `ground`).
- [x] The map has the dialogue panel: replies and permission answers work there, under the same rules as in an office.
- [x] A click on a desk goes there, a second one walks in. Escape steps back out, and opens the settings from the map.
- [x] Custom worlds from text files in `~/.config/work-os/worlds`.
- [x] Whole messages with notifications, and the guide with CI: one branch each, merged one at a time.
- Limit: agents of the offices you are not in stand at their place, without walking.

## Phase 10: the messenger

- [x] A command of yours in `~/.config/work-os/bulletin`: each `- ` line it prints is brought by a messenger, who waits until you read it (`bulletin.blood`). Work OS knows nothing about what is reported.
- Limit: what you have read is forgotten when the app closes, so he comes back at each launch while something is wrong.

## Settled decisions

- Sprites are procedural shapes (no PNG files; `pkg/image` is not needed).
- The project list lives in `~/.config/work-os/projects` as `name=path` lines and falls back to surveying `~/projects` when the config file is absent.
- Enter spawns `$EDITOR` (falling back to `code`) with `std.sys.spawn_io` and leaves the window open, whether or not the project has a session. A failure goes to the status line.
- The window loop uses `ui.app.Runner`; each `app_shell` turn re-declares the window at `window_size(project count)` and the `every` poll timer, so timers are keyed by name and never stack.
- Limit: the app-level theme toggle does not change native window chrome under `ui.app.Runner` (the same limit as the former `ui.app.run`).
- The editor starts through a short `sh` that backgrounds it and exits, so init reaps it and no zombie stays while the app lives.
- Keys 1..9 target the first nine tiles. Arrows move on the grid while the draft is empty: right and left follow the columns (down-right, up-left), down and up follow the rows (down-left, up-right).
