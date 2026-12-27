# bloodwork

[![Work OS: a tiny isometric office for your coding agents](video/poster.png)](video/work-os.mp4)

**Work OS**: a tiny isometric office for your coding agents, written in [Blood](https://github.com/anomalyco/blood). Hence *bloodwork*, and yes, you check it with `blood test`.

![An office: one desk per project, agents typing, napping, or walking over with a question](docs/office.png)

Every opencode or Claude Code session is an employee at its project's desk. Working ones type, idle ones nap, and the ones that need an answer walk over to the rug and wave. Each folder of repositories is its own office, and all the offices share one floor, which is where you start.

![The map: every office on one floor](docs/campus.png)

**[Try the demo in your browser](https://vasilvestre.dev/bloodwork/)**: fake data, mouse only. The arrow keys and `Ctrl` shortcuts need the desktop app ([limits](web/README.md#limits)).

An agent can also work [in a container, on a desktop of its own](npc-desks/README.md), which you watch from its office.

Early prototype. Linux only so far, tried on COSMIC with Blood 0.0.25, which is pre-alpha itself.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/vasilvestre/bloodwork/main/scripts/update.sh | sh -s install stable
```

This puts `work-os` in `~/.local/bin`. `install unstable` gets the build of the last commit instead. It needs Linux x86_64 with AVX2 and glibc 2.39 or later (Ubuntu 24.04), a Vulkan driver, and the Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig libraries, which most desktops have.

Work OS then looks for a new version when it starts and every 6 hours, downloads it in the background, and tells you once it is ready. `u` shows what changed and restarts on it: nothing changes before you say so. The channel, stable or unstable, is in the settings.

## Build

You need Blood 0.0.25, Clang 19, a Vulkan driver, wgpu-native v29, and the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig. [CONTRIBUTING.md](CONTRIBUTING.md#setup) says how to get them.

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh   # works around a compiler flag in 0.0.25
blood pkg fetch                            # once
blood run app.main
```

## First steps

The first launch asks which folders hold your projects. After that, click a desk to go there and answer its agent, and click it again, or press `Enter`, to walk into its office. There, `Enter` or a click on an agent opens your discussion with it. `Space` goes to the next agent waiting for you. `Esc` steps back out to the map, then opens the settings.

`w` changes the costumes and the furniture, and a text file is enough to [make your own world](docs/guide.md#your-own-world).

## Read more

- [Guide](docs/guide.md): offices, keys, settings files, hiring and firing, your own worlds, troubleshooting
- [Architecture](docs/architecture.md): the modules, the workers, and how a frame is drawn
- [Contributing](CONTRIBUTING.md): setup, commands, releases, and how to add a built-in world

## License

[MIT](LICENSE)
