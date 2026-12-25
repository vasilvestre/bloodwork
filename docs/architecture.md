# Architecture

Work OS is one Blood package, one namespace (`app`) and one window. [PLAN.md](../PLAN.md) keeps the decisions and their reasons.

## Modules

| File in `src/` | Does |
|---|---|
| `app.blood` | `State`, `Msg`, `Board`, the message handlers, opening the editor, and `main` |
| `projects.blood` | reads the `projects` file, or searches the chosen folders |
| `staff.blood` | finds repositories, groups them into offices, decides who has a desk, and moves you between offices |
| `sessions.blood` | asks opencode and Claude Code for their sessions; the discovery and sending workers; reading and writing the board |
| `reply.blood` | the draft, replies and permission answers |
| `settings.blood` | the settings and folders pages, and their files |
| `view.blood` | `draw_ui`: the page to draw, the footer, the counters, and every key |
| `scene.blood` | floor geometry, the `Pen` that draws triangles, and `crowd_mesh`, which builds an office |
| `room.blood` | walls, floor and furniture |
| `people.blood` | characters, and the paths they walk |
| `leave.blood` | the walk of someone fired or hired |
| `campus.blood` | the office tabs, signs and doors, the former staff page, and the world picker |
| `map.blood` | the map of all offices, and the clickable signs at the doors |
| `world.blood` | the list of worlds, and which one draws each part of the room |
| `world_*.blood` | one world each |
| `music.blood` | the scores, the sound they become, and the music worker |

`*_tests.blood` files hold the tests.

## State and messages

The window's loop owns the `State`. `ui.app.Runner` turns each key, click and timer into a `Msg`, and `update_main` handles it:

1. `on_msg` does what touches the disk or starts a program: opening the editor, saving a setting.
2. `update` changes the state and nothing else, which is what most tests call.
3. `board_read` takes in what the workers found.

Two timers send messages: `poll` every 2 seconds, and `tick` every 450 ms, which moves the small animations and only runs while there is something to animate.

`State.roster` and `State.crew` hold every project and session. `State.projects` and `State.sessions` hold the current office only, numbered from 0. `arrange` fills the second pair from the first after any change.

## Workers and the board

Agent commands can take a second each, so the window never waits for them. `main` forks three workers, and they share one `Board` behind a mutex:

| Worker | Reads from the board | Writes to the board |
|---|---|---|
| `discover_worker` | | sessions, projects with their last activity, the time |
| `send_worker` | the reply or answer to send, whether the window is closing | why it failed, or nothing |
| `music_worker` | the world whose music should play | |

- `discover_worker` asks the agents, publishes, then waits 2 seconds, or 5 when nothing changed. Every 12 rounds, or as soon as the `root` file changes, it searches the disk again.
- `send_worker` looks for something to send every 30 ms. Only one reply or answer is on its way at a time.
- `board_read` uses `try_with_mutex`: if a worker holds the board, the window keeps what it has and tries again on the next message.
- When an agent command fails, its previous sessions stay. A failure is not the same as nobody there.
- The numbers in `Session.project` refer to a given roster, so a new roster is published together with its sessions.

When the window closes, discovery and music are cancelled. The sender is not: it first sends what is left.

## How a frame is drawn

`draw_ui` in `view.blood` describes the whole window from the `State`. It changes nothing. For the office page:

1. `room` gives the size of the floor from the number of desks, and `fit_scene` scales it to the window. It never enlarges it.
2. `walk_to` gives where each character is now. The target is a desk or a place in the waiting queue. A spring from `pkg/ui` moves along the route, so no position is stored in the `State`.
3. `crowd_mesh` builds one list of triangles: walls and floor first, then furniture and people sorted from the back of the room to the front. There is no depth buffer, so what is drawn later covers what came before.
4. `move_mesh` scales and shifts the triangles. While you change office, the next one is drawn beside it and both slide. On the way to or from the map, `map_mesh` draws every office.
5. `v.tris` draws the triangles in one go. Name plates, counters and door signs go on top, with invisible boxes that receive the clicks.
6. The footer comes last, then the keys of the page.

Floor positions are `u` (down and right on screen), `v` (down and left) and a height `z`. `project_uv` turns them into window positions:

```
x = ox + u - v
y = oy + (u + v) / 2 - z
```

There are no image files: everything is drawn with `Pen`, in blocks, flat patches, rectangles and discs.
