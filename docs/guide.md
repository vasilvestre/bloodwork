# Guide

- [Offices and desks](#offices-and-desks)
- [Agents](#agents)
- [The messenger](#the-messenger)
- [Keys](#keys)
- [Hiring and firing](#hiring-and-firing)
- [Worlds and music](#worlds-and-music)
- [Updates](#updates)
- [Files](#files)
- [Troubleshooting](#troubleshooting)

## Offices and desks

Work OS looks for projects in the folders you chose, `~/projects` by default. The first launch opens the settings: press the right arrow on the first line, or click it, to list the folders of your home that hold repositories, and tick the ones you want. `Enter` starts with the settings as they are, and `Esc` on the map opens them again later.

- Each folder directly inside a chosen folder gets a desk, repository or not. A folder without any repository only shows once an agent works there, or if you hire it.
- A folder with several repositories up to two levels below it is its own office, with its own sign, colour and door. A desk named `reception` appears there when an agent is started in the folder itself.
- A repository that holds several others is an office too.
- If a chosen folder is itself a repository, it is one desk, and nothing inside it is searched.
- Hidden folders, `node_modules`, `vendor` and `target` are skipped.

To choose projects one by one instead, list them in [`projects`](#projects).

With several offices, Work OS opens on the map: every office on one floor, joined by corridors, with the agents at work in each. With a single office, it opens inside it.

![The map: every office on one floor](campus.png)

On the map, click a desk to go there: the panel below shows its agent, and you can answer from there. Click the same desk again, or press `Enter`, to walk in. `Esc` or `,` takes you back out.

Inside an office, walk to the next one through the door on the left wall or the open side on the right: click its sign, or keep pressing an arrow.

## Agents

Work OS asks the `opencode` and `claude` commands which sessions exist. Neither is required: one that is missing or fails to answer just shows nobody new.

- **opencode**: sessions that are running, or waiting for a permission or an answer. An opencode session that is done leaves the room.
- **Claude Code**: every session `claude agents` lists. Those idle for more than a day are hidden, unless they wait for you. The settings change that delay.

A session sits at the project whose folder it was started in, or the closest one above. Sessions outside your projects are not shown.

A session's discussion header and panel show the repository and the worktree or branch it is really editing. When two active agents share one checkout, or two checkouts of one repository write the same file, both carry a warning marker and the panel says why. Only file writes in the agent's transcript count: changes made through shell commands are missed.

### Employees in a container

An agent can also work in a Docker container, on a [Sanguine](https://github.com/vasilvestre/sanguine) desk of its own. [npc-desks](../npc-desks/README.md) makes such containers, and Work OS works without them. Every running container with the label `npc-desk.url` gets a desk inside a shipping container with a glass front: this employee sees none of your files. It is in the office of the project named by the label `npc-desk.project`, a folder of yours, and else in an office named NPC. The value of `npc-desk.url` is the address of its Sanguine, such as `http://npc1.localhost:7401`.

- Work OS asks the `opencode-native` inside the container, the Rust client of opencode. It shares none of your files with it, and never looks up a path the container reports.
- `v` shows the employee's desk inside the window, where your keys and mouse act on it. `F10` or a click on `Back` returns to the office; every other key goes to the desk. The container needs the program `npc-helper`, so a desk made by an older version has to go through `npc-desks/upgrade.sh` first.
- `e` opens the employee's desk in your browser instead of your editor. This needs `xdg-open`.
- An employee who is done stays at its desk, so that you can still read its discussion or send it a message. It leaves when its container stops.
- One container is asked per round, so with several of them the news can be a few seconds old.

### The supervisor

The employees can have a supervisor, who takes a whole request, splits it between them and checks their work. Its desk is the first one in the office NPC, and you talk to it as to any agent: your message is a request, or the answer to the question it asks. It runs on your machine, not in a container, so `v` and `e` have nothing to show.

It appears when the file `~/.config/work-os/supervisor` holds the command that runs it. [npc-desks](../npc-desks/README.md#the-supervisor) says how to set it up. Work OS runs that command in a shell, as you, and passes it your message as an argument. Files you attach stay out of its reach.

### Discussions

Click an agent in its office, or its panel at the bottom, on the map too, to read your discussion with it: its last messages, and, while it works, what it thinks and does. In an office, `Enter` opens it as well. Meanwhile the arrows leave the office alone. `Tab` and `Space` go on to another agent's discussion, and `Esc` closes it.

### Notifications

A desktop notification tells you when an agent starts waiting for you: once per question, and not for those already waiting at launch. It needs `notify-send`, and the settings turn it off.

### Replies

Click the reply box, type, and press `Enter` to answer. Opening a discussion puts you in that box:

- **opencode**: sends a prompt, or answers the question it is asking.
- **Claude Code**: writes into the session, wherever it is open: a terminal, the Claude app or the background. Both places show the same conversation. Claude is told that the message comes from another session, so it does not count as your answer to a permission request: give that one in the session itself. This needs `socat` or `nc`. A background session that has stopped is started again, in a folder Claude Code already trusts.

A message holds up to 2,000 characters. `+ file`, or `Ctrl+O` in the reply box, chooses files to go with it: their paths join your message, and the agent opens them itself. It may ask for permission when a file is outside its project. This needs `zenity`.

`Ctrl+V` in the reply box pastes text, a screenshot, or files copied in your file manager. A pasted picture is saved in `~/.cache/work-os/pasted`, and its path joins your message. This needs `wl-clipboard`, or `xclip` under X11.

`y` allows an opencode permission once, and only for file reads and external folders shown in full. Shell commands and edits must be allowed in the agent's own terminal, because opencode may not report all of what they do. `n` rejects any of them.

## The messenger

A messenger can bring you what your agents do not say: a backup that failed, a disk that fills up. Write one shell command in `~/.config/work-os/bulletin`, for example `~/bin/bulletin`. Work OS runs it at startup, every 10 minutes, and as soon as the file changes.

- Each line of its output that starts with `- ` is one thing to know. The rest is ignored.
- With something new, the messenger walks in and waits at the bottom left. Click him, or press `b`, to read it: he then stays away until another line appears.
- With nothing to say, he does not come.
- If the command fails or takes more than 30 seconds, he comes to say so. It must exit with 0 even when it reports a problem.

## Keys

On the map and in an office:

| Key | Does |
|---|---|
| click, arrows | pick a project; left and right also go on to the next office |
| `1`-`9` | on the map, walk into an office; in an office, pick a project |
| `PageUp` / `PageDown` | previous / next office |
| `Ctrl`+`K` | search projects and sessions |
| `,` or `o` | the map, or back into the office |
| `Space` | next agent waiting for you, in any office |
| `Tab` | next agent of the same project |
| `Enter` | on the map, walk in; in an office, read the discussion with the agent, or open the project at an empty desk; or send the reply you typed |
| click an agent, or the panel below | read the discussion with it |
| `e` | in an office or a discussion, open the project in `$EDITOR` (or `code`), or the desk of an [employee in a container](#employees-in-a-container) |
| `v` | in an office or a discussion, show the desk of an [employee in a container](#employees-in-a-container) in the window; `F10` leaves it |
| `y` / `n` | allow once / reject an opencode permission |
| `f` / `h` | fire the selected project / former staff |
| `w` / `m` | worlds / music |
| `t` | dark or light |
| `u` | what changed, and restart on the update |
| `b` | what the messenger brought |
| `r` | show the latest news now rather than within 2 seconds |
| `Esc` | drop the reply you were typing, close the discussion, go back to the map, then to the settings: one at a time |
| `q` | quit |

Shortcuts follow the character your keyboard layout produces: on AZERTY the key labelled `q` quits and the key labelled `a` does nothing. Digits work whether your layout needs Shift for them or not.

While a reply is unsent, arrows and page changes wait: send it, or press `Esc`. Clicking another project drops it. In the reply box, letters are text and not shortcuts.

On the other pages:

| Page | Keys |
|---|---|
| Worlds | arrows pick and turn the page, `Enter`, a click or `1`-`8` puts one on |
| Former staff | arrows pick, `Enter` or a click hires back |
| Settings | up and down pick, left and right change, `Enter` on the first line lists the folders, except on the first launch |
| Folders | arrows pick, `Enter` or a click ticks |
| What changed | `Enter` restarts on the new version, once it is ready |

`Esc` goes back from each of them. Leaving the settings saves them.

## Hiring and firing

A project keeps its desk while something happens there: a git commit or checkout, or a Claude Code or opencode session. After 7 idle days it is let go. The settings or [`idle-days`](#idle-days) change that. Projects you listed by hand in [`projects`](#projects) stay until you fire them.

`f` fires the selected project now, unless an agent is there. `h` lists the former staff and hires them back. New activity also brings a project back by itself, even one you fired. A project hired back by hand counts as active from that moment.

Firing only clears a desk: it never touches your files.

## Worlds and music

Same agents, same work, other costumes. `w` opens the picker: Office, Dark Tower, Mutant School, Hero Tower, Paper Company, Blood Castle, Space Opera, and the Multiverse, where offices wear different worlds and the doors are portals.

![The world picker](worlds.png)

### Your own world

A text file in `~/.config/work-os/worlds/` is a world: a built-in one to borrow the furniture, costumes and music from, and the colours and words you want to change. Only the name is required.

```
base=Space Opera
name=Neon Arcade
floor=#1A1033
fired=is out of coins
```

Start from [worlds/neon.world](worlds/neon.world), which explains every key, then restart Work OS: your worlds come after the built-in ones in the picker. A file with a mistake is left out, and a message says which line to fix.

### Music

`m` turns on a very quiet 8-bit loop that follows the world you are in. It is off by default. The scores are typed into [src/music.blood](../src/music.blood): public-domain themes by Grieg, Bach, Holst and Wagner, and a few originals. It plays through the first of `pw-play`, `paplay` and `aplay` that is installed. The sound files are made once and kept in `~/.cache/work-os`.

### Thoughts

Every agent has a name drawn at random from the world it works in, such as a vampire name in the Blood Castle. An agent keeps its name for as long as its session lives, and gets another one when you change world.

Now and then an agent has something on its mind, at its desk or in its sleep, and a little cloud shows it. Each world has its own thoughts: vampires want blood. The jokes are built in. The settings can turn them off, or have Claude or opencode write new ones: one request a day on your account, which says nothing about your projects. No AI is asked unless you pick one. The answer is kept in `~/.cache/work-os`.

The worlds are affectionate parodies, drawn from scratch and not affiliated with anyone.

## Updates

An installed Work OS looks for a new version when it starts and every 6 hours, and downloads it in the background. "Update ready" then shows under the counters. `u` lists what changed, and `Enter` there restarts on the new version: nothing changes before that.

The settings choose the channel. Stable gets the tagged releases, unstable gets a build of each change to `main`. A copy built from source does not update itself.

Versions are kept in `~/.local/share/work-os`, the one in use and the one before it. To go back, replace `VERSION` with the name of the older folder, then restart Work OS:

```sh
sh ~/.local/share/work-os/VERSION/update.sh apply VERSION
```

## Files

Everything is plain text in `~/.config/work-os/`. Every file is optional, and the app writes all of them except `projects`, `bulletin`, `supervisor` and `worlds/`. Files are read at startup unless noted, so edit them while the app is closed: leaving the settings page rewrites `root`, `idle-days`, `idle-hours`, `theme`, `notify`, `thoughts` and `channel`.

| File | Holds | Without it |
|---|---|---|
| [`projects`](#projects) | your own list of projects | the folders in `root` are searched |
| [`root`](#root) | folders to search | `projects`, meaning `~/projects` |
| [`idle-days`](#idle-days) | days before an idle project is let go | `7` |
| [`idle-hours`](#idle-hours) | hours before an idle Claude Code session is hidden | `24` |
| [`staff`](#staff) | who you fired and hired | nobody |
| `theme` | `dark` or `light` | `dark` |
| `world` | the name of a world, as the picker shows it | `Office` |
| [`worlds/`](#your-own-world) | your own worlds, one file each | the built-in ones |
| `music` | `on` or `off` | `off` |
| `notify` | `on` or `off`, read each time an agent starts waiting | `on` |
| [`bulletin`](#the-messenger) | a command whose output the messenger brings, reread every 2 seconds | no messenger |
| [`supervisor`](#the-supervisor) | the command that runs the supervisor of your employees, reread every few seconds | no supervisor |
| `thoughts` | `off`, `jokes`, `claude` or `opencode` | `jokes` |
| `channel` | `stable` or `unstable` | `stable` |

### projects

One `name=/path` per line. `~/` works, blank lines and lines starting with `#` are skipped.

```
# name=path
api=~/work/api
site=/srv/www/site
```

**When this file exists, the folders in `root` are not searched**, even if the file is empty or has no valid line. The folders ticked in the settings then change nothing, and the settings say so once a project is listed. Delete or rename the file to search them again.

Projects in the same parent folder share an office. The app rereads this file about once a minute.

### root

One folder per line. A path that does not start with `/` starts at your home, with or without `~/`. The settings only offer folders directly in your home, plus those already in this file, so folders elsewhere go here by hand. The app rereads this file every few seconds.

```
projects
work/clients
/srv/repos
```

### idle-days

A whole number from 1 to 36500. Anything else counts as 7.

### idle-hours

A whole number from 0 to 876000. `0` never hides a session. Anything else counts as 24.

### staff

One decision per line: `fired` or `hired`, the time in seconds since 1970, and the path. The app writes it when you press `f` or hire someone back. Deleting it forgets all your decisions.

```
fired 1798196786 /home/you/projects/old-site
```

## Troubleshooting

### `GNU-style inline assembly is disabled`

`BLOOD_CC` is not set. Blood 0.0.25 passes a flag that its own UI package does not compile with, and the wrapper removes it. From the root of the repository:

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh
```

The wrapper runs `clang-19`, so that command must exist.

### `missing or invalid package provenance receipt`

Run `blood pkg fetch` once.

### `built without the wgpu-native v29 renderer`

The headers `webgpu/webgpu.h` and `webgpu/wgpu.h` were not found when the app was compiled. [Install wgpu-native](../CONTRIBUTING.md#wgpu-native), then run again.

If the app compiles but does not start because `libwgpu_native.so` is missing, run `sudo ldconfig`, so that the system notices the library in `/usr/local/lib`.

### `built without Wayland/XCB/xkbcommon headers`

The dev packages are missing. [Install them](../CONTRIBUTING.md#setup), then run again.

### `ui wgpu: no adapter`

No Vulkan driver works. `vulkaninfo --summary` should list a device. Install the driver of your graphics card, or `mesa-vulkan-drivers` on Ubuntu, which also has a slow one that needs no graphics card.

### `editor not found`

`e` starts `$EDITOR`, or `code` when it is not set. So does `Enter` at an empty desk. Set it to a program that is in your `PATH`, with flags if you like:

```sh
export EDITOR="code --new-window"
```

- The path of the program cannot hold spaces.
- An editor that lives in a terminal, such as `vim`, needs a terminal of its own: `EDITOR="xterm -e vim"`.
- An app started from a desktop menu may not see what your shell exports.

### A project is missing

- Look in the former staff with `h`: it may just be idle.
- If `~/.config/work-os/projects` exists, only the projects listed there are shown.
- Otherwise, check that its folder is ticked in the settings. Repositories nested deeper than the search goes are missed: add their parent folder to [`root`](#root).

### An agent is missing

- `claude agents --json` or `opencode api GET /api/session/active` should list it. Each has one second to answer.
- It must work in the folder of one of your projects, or below it.
- A Claude Code session may be hidden because it is idle: see [`idle-hours`](#idle-hours).

### `workspace not trusted`

This is for a background session that has stopped. Open Claude Code in that folder once and accept its question, then send the reply again.
