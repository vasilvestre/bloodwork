# bloodwork

**Work OS**: a tiny isometric office for your coding agents, written in [Blood](https://github.com/anomalyco/blood). Hence *bloodwork*, and yes, you check it with `blood test`.

![An office: one desk per project, agents typing, napping, or walking over with a question](docs/office.png)

Every opencode or Claude Code session is an employee at its project's desk. Working ones type, idle ones nap, and the ones that need an answer walk over to the rug and wave.

Each folder of repositories is its own office, with its own walls, sign and door. A repository that holds others gets one too.

Work OS opens on the whole floor: every office, joined by corridors, with the agents at work in each. Click a desk to go there and answer its agent, and click it again, or press `Enter`, to walk in. `Esc` steps back out. Arrows go from desk to desk, and on to the next office.

![The map: every office on one floor](docs/campus.png)

## Worlds

Same agents, same work, other costumes. `w` opens the picker: Dark Tower, Mutant School, Hero Tower, Paper Company, Blood Castle, Space Opera, and the Multiverse, where every office is a different one and the doors are portals.

![The world picker](docs/worlds.png)

Make your own with a text file in `~/.config/work-os/worlds/`: a built-in world to borrow the furniture from, and the colours and words you want to change. Start from [docs/worlds/neon.world](docs/worlds/neon.world), which explains every line, then restart. A file with a mistake is left out, and the picker says which line to fix.

`m` turns on a very quiet 8-bit loop that follows the world you are in. It is off by default. The scores are typed into [src/music.blood](src/music.blood): public-domain themes by Grieg, Bach, Holst and Wagner, and a few originals. It plays through `pw-play`, `paplay` or `aplay`, whichever is there.

Now and then an agent has something on its mind, at its desk or in its sleep, and a little cloud shows it. Each world has its own: vampires want blood. The jokes are built in. The settings can turn them off, or have Claude or opencode write new ones: one request a day on your account, which says nothing about your projects. No AI is asked unless you pick one.

The worlds are affectionate parodies, drawn from scratch and not affiliated with anyone.

Early prototype. Linux only so far, tried on COSMIC with Blood 0.0.22, which is pre-alpha itself.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/vasilvestre/bloodwork/main/scripts/update.sh | sh
```

This puts `work-os` in `~/.local/bin`. Add `-s install unstable` after `sh` for the build of the last commit instead of the last stable release. It needs Linux x86_64 with AVX2 and glibc 2.39 or later (Ubuntu 24.04), a Vulkan driver, and the Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig libraries, which most desktops have.

Work OS then looks for a new version when it starts and every 6 hours, downloads it in the background, and tells you once it is ready. `u` shows what changed and restarts on it: nothing changes before you say so. The channel, stable or unstable, is in the settings.

## Release

Every push to `main` replaces the [unstable release](https://github.com/vasilvestre/bloodwork/releases/tag/unstable). A tag makes a stable one:

```sh
git tag v0.1.0 && git push origin v0.1.0
```

The changelog is the list of commit subjects since the last stable tag, so write them for users.

## Build

You need Blood 0.0.22, Clang 19, a Vulkan driver, wgpu-native v29, and the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig.

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh   # works around a compiler flag in 0.0.22
blood run app.main
blood test
```

Projects come from `~/.config/work-os/projects`, one `name=/path` per line. Without that file, Work OS looks for repositories in `~/projects`, a few folders deep. The first launch finds the folders of your home that hold repositories and lets you tick several. `Esc` on the map opens these settings again. Folders elsewhere go in `~/.config/work-os/root`, one path per line.

## Hiring and firing

A project keeps its desk while something happens there: a git commit or checkout, or a Claude Code or opencode session. After 7 idle days it is let go. Put another number in `~/.config/work-os/idle-days` to change that. Projects you listed by hand stay until you fire them.

`f` fires the selected project now, `h` lists the former staff and hires them back. New activity also brings a project back by itself. Claude Code sessions idle for more than a day are left out too, unless they wait for you; the settings change that delay. Firing only clears a desk: it never touches your files. The decisions are kept in `~/.config/work-os/staff`.

## Keys

| Key | Does |
|---|---|
| click, arrows | pick a project, in any office |
| `1`-`9` | pick an office on the map, or a project inside one |
| `PageUp` / `PageDown` | previous / next office |
| `,` or `o` | the map, or back into the office |
| `Space` | next agent waiting for you, in any office |
| `f` / `h` | fire the selected project / former staff |
| `Tab` | next agent |
| `Enter` | on the map, walk in; in an office, open the project in `$EDITOR` (or `code`); or send the reply you typed |
| `y` / `n` | allow once / reject an opencode permission |
| `Esc` | back to the map, then the settings |
| `w` / `m` | worlds / music |
| `u` | what changed, and restart on the update |
| `t` / `r` / `q` | theme / refresh / quit |

`y` only works for file reads and external folders shown in full. Shell commands and edits must be allowed in the agent's own terminal, because opencode may not report all of what they do.

## License

[MIT](LICENSE)
