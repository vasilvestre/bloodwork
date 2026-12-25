# bloodwork

**Work OS**: a tiny isometric office for your coding agents, written in [Blood](https://github.com/anomalyco/blood). Hence *bloodwork*, and yes, you check it with `blood test`.

![The office: one desk area per project, agents typing, napping, or walking over with a question](docs/office.png)

Every opencode or Claude Code session is an employee at its project's desk. Working ones type, idle ones nap, and the ones that need an answer walk over to the rug and wave.

Early prototype. Linux only so far, tried on COSMIC with Blood 0.0.22, which is pre-alpha itself.

## Run

You need Blood 0.0.22, Clang 19, a Vulkan driver, wgpu-native v29, and the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig.

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh   # works around a compiler flag in 0.0.22
blood run app.main
blood test
```

Projects come from `~/.config/work-os/projects`, one `name=/path` per line. Without that file, every folder in `~/projects` gets a desk.

## Keys

| Key | Does |
|---|---|
| click, `1`-`9`, arrows | pick a project |
| `Tab` | next agent |
| `Enter` | open the project in `$EDITOR` (or `code`), or send the reply you typed |
| `y` / `n` | allow once / reject an opencode permission |
| `t` / `r` / `q` | theme / refresh / quit |

`y` only works for file reads and external folders shown in full. Shell commands and edits must be allowed in the agent's own terminal, because opencode may not report all of what they do.

## License

[MIT](LICENSE)
