# bloodwork

**Work OS**: a tiny isometric office for your coding agents, written in [Blood](https://github.com/anomalyco/blood). Hence *bloodwork*, and yes, you check it with `blood test`.

![An office: one desk per project, agents typing, napping, or walking over with a question](docs/office.png)

Every opencode or Claude Code session is an employee at its project's desk. Working ones type, idle ones nap, and the ones that need an answer walk over to the rug and wave. Each folder of repositories is its own office, and `,` shows them all on one map.

Early prototype. Linux only so far, tried on COSMIC with Blood 0.0.22, which is pre-alpha itself.

## Run

You need Blood 0.0.22, Clang 19, a Vulkan driver, wgpu-native v29, and the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig. [CONTRIBUTING.md](CONTRIBUTING.md#setup) says how to get them.

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh   # works around a compiler flag in 0.0.22
blood pkg fetch                            # once
blood run app.main
```

The first launch asks which folders hold your projects. After that, arrows walk, `Enter` opens a project, `Space` goes to the next agent waiting for you, and `Esc` opens the settings.

## Read more

- [Guide](docs/guide.md): offices, keys, settings files, hiring and firing, troubleshooting
- [Architecture](docs/architecture.md): the modules, the workers, and how a frame is drawn
- [Contributing](CONTRIBUTING.md): setup, commands, and how to add a world

## License

[MIT](LICENSE)
