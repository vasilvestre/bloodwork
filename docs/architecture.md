# Architecture

Work OS is one Blood package, one namespace (`app`) and one window. [PLAN.md](../PLAN.md) keeps the decisions and their reasons.

## Modules

| File in `src/` | Does |
|---|---|
| `app.blood` | `State`, `Msg`, `Board`, the message handlers, opening the editor, and `main` |
| `projects.blood` | reads the `projects` file, or searches the chosen folders |
| `staff.blood` | finds repositories, groups them into offices, decides who has a desk, and moves you between offices |
| `sessions.blood` | asks opencode and Claude Code for their sessions; the discovery and sending workers; reading and writing the board |
| `talk.blood` | the discussion with an agent: reading it, its worker, and the chat bubbles |
| `notify.blood` | which sessions began to wait, and the desktop notification |
| `desks.blood` | employees in containers: finding their desks, asking the opencode inside, opening a desk in the browser |
| `watch.blood` | the desk of a contained employee inside the window: its page, its worker, and the lines that carry your keys and clicks |
| `files.blood` | what is added to a reply: files from the chooser or the clipboard, pasted text and pictures, and the worker that gets them |
| `reply.blood` | the draft, replies and permission answers |
| `settings.blood` | the settings and folders pages, and their files |
| `view.blood` | `draw_ui`: the page to draw, the footer, the counters, and every key |
| `scene.blood` | floor geometry, the `Pen` that draws triangles, and `crowd_mesh`, which builds an office |
| `room.blood` | walls, floor and furniture |
| `people.blood` | characters, and the paths they walk |
| `leave.blood` | the walk of someone fired or hired |
| `campus.blood` | the office tabs, signs and doors, the former staff page, and the world picker |
| `map.blood` | the map of all offices, and the clickable signs at the doors |
| `world.blood` | the list of built-in worlds, and which one draws each part of the room |
| `own_world.blood` | the worlds people write themselves: reading the files, and which world is worn |
| `world_*.blood` | one world each |
| `music.blood` | the scores, the sound they become, and the music worker |
| `thoughts.blood` | the thought clouds, their jokes for each world, and the worker that has an AI write them |
| `update.blood` | the update worker, the restart on a new version, and the page that says what changed |

`*_tests.blood` files hold the tests. `scripts/update.sh` ships next to the program and does the work of installing and updating; `scripts/update-test.sh` tests it.

## State and messages

The window's loop owns the `State`. `ui.app.Runner` turns each key, click and timer into a `Msg`, and `update_main` handles it:

1. `on_msg` does what touches the disk or starts a program: opening the editor, saving a setting, restarting on an update.
2. `update` changes the state and nothing else, which is what most tests call.
3. `board_read` takes in what the workers found.

Two timers send messages: `poll` every 2 seconds, and `tick` every 450 ms, which moves the small animations and only runs while there is something to animate.

`State.roster` and `State.crew` hold every project and session. `State.projects` and `State.sessions` hold the current office only, numbered from 0. `arrange` fills the second pair from the first after any change. On the map too, there is a current office: the one that holds the selected desk.

## Workers and the board

Agent commands can take a second each, so the window never waits for them. `main` forks nine workers, and they share one `Board` behind a mutex:

| Worker | Reads from the board | Writes to the board |
|---|---|---|
| `discover_worker` | | sessions, projects with their last activity, the time |
| `send_worker` | the reply or answer to send, whether the window is closing | why it failed, or nothing |
| `music_worker` | the world whose music should play | |
| `talk_worker` | the discussion that is open | its last messages, and what the agent is doing |
| `update_worker` | | the version that is downloaded and ready |
| `bulletin_worker` | | what your own command reports |
| `muse_worker` | who writes the thoughts | what they wrote, whether they failed |
| `watch_worker` | the desk to show, its size, your keys and clicks | its last picture, or why there is none |

- `discover_worker` asks the agents, publishes, then waits 2 seconds, or 5 when nothing changed. When a session begins to wait, it sends the desktop notification. Every 12 rounds, or as soon as the `root` file changes, it searches the disk again.
- `send_worker` looks for something to send every 30 ms. Only one reply or answer is on its way at a time.
- `talk_worker` looks for a newly opened discussion every 100 ms, and reads the open one again every 1.5 seconds. It skips a Claude Code transcript whose size did not change, and reads only its last 8 MB.
- `update_worker` runs `update.sh fetch` every 6 hours, 10 minutes after a failure, or as soon as the channel changes. It does nothing in a copy built from source.
- `bulletin_worker` runs the command in the `bulletin` file every 10 minutes, or as soon as the file changes. A failure is reported like news.
- `muse_worker` does nothing unless the settings name an AI. Then it asks for thoughts once a day, or an hour after a failure.
- `board_read` uses `try_with_mutex`: if a worker holds the board, the window keeps what it has and tries again on the next message.
- When an agent command fails, its previous sessions stay. A failure is not the same as nobody there.
- The numbers in `Session.project` refer to a given roster, so a new roster is published together with its sessions.

When the window closes, discovery, music, discussions, updates and the desk on show are cancelled. The sender is not: it first sends what is left.

## How a frame is drawn

`draw_ui` in `view.blood` describes the whole window from the `State`. It changes nothing. For an office:

1. `room` gives the size of the floor from the number of desks, and `fit_scene` scales it to the window. It never enlarges it.
2. `walk_to` gives where each character is now. The target is a desk or a place in the waiting queue. A spring from `pkg/ui` moves along the route, so no position is stored in the `State`.
3. `crowd_mesh` builds one list of triangles: walls and floor first, then furniture and people sorted from the back of the room to the front. There is no depth buffer, so what is drawn later covers what came before.
4. `move_mesh` scales and shifts the triangles. While you change office, the next one is drawn beside it and both slide.
5. `v.tris` draws the triangles in one go. Name plates, counters and door signs go on top, with invisible boxes that receive the clicks.
6. The footer comes last, then the keys of the page.

The map draws the current office the same way, with its characters walking. `map_mesh` then adds the other offices, where nobody walks, and scales them all. `draw_campus` puts the signs and the clickable desks on top. `State.floor` remembers that you are on the map while another page is open, and a spring moves the camera between the map and an office.

`State.world` is always a built-in world, and it decides the furniture. When you wear one of your own, `State.worn` holds its colours and words, and `State.world` is its base.

Floor positions are `u` (down and right on screen), `v` (down and left) and a height `z`. `project_uv` turns them into window positions:

```
x = ox + u - v
y = oy + (u + v) / 2 - z
```

There are no image files: everything is drawn with `Pen`, in blocks, flat patches, rectangles and discs.
