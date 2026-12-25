# Contributing

Blood is pre-alpha and changes with each version. Use 0.0.22, and read `blood guide` rather than trusting memory. [AGENTS.md](AGENTS.md) lists what surprises people about the language and its UI package, and [docs/architecture.md](docs/architecture.md) explains the code.

## Setup

You need Linux, and:

- [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22). The installer puts it in `~/.blood`. Add `~/.blood/bin` to your `PATH`.
- Clang 19, as the command `clang-19`
- a Vulkan driver
- the dev packages for Wayland, XCB, xkbcommon, FreeType, HarfBuzz and Fontconfig
- wgpu-native v29

On Ubuntu 24.04, all but Blood and wgpu-native are packages:

```sh
sudo apt install clang-19 mesa-vulkan-drivers libwayland-dev libxcb1-dev libxkbcommon-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev
```

### wgpu-native

Download `wgpu-linux-x86_64-release.zip` from [wgpu-native v29.0.1.1](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1) and unpack it. Then, from the folder you unpacked it in:

```sh
sudo cp -r include/webgpu /usr/local/include/
sudo cp lib/libwgpu_native.so /usr/local/lib/
sudo ldconfig
```

### Every shell

From the root of the repository:

```sh
export BLOOD_CC=$PWD/scripts/blood-cc.sh
```

Blood 0.0.22 passes a compiler flag that its own UI package does not compile with. The wrapper removes it. Without it, `blood build`, `blood test` and `blood run` fail.

Run `blood pkg fetch` once before anything else.

## Commands

| Do | Command |
|---|---|
| run the app | `blood run app.main` |
| test after each change | `blood test` |
| test one thing | `blood test -k worlds` |
| check before you finish | `blood check`, then `blood lint` |
| test the updater | `scripts/update-test.sh` |
| test the guide against the code | `scripts/guide-test.sh` |
| build a binary | `blood build` (writes `app` here; do not commit it) |

`blood lint` prints advice about existing code. Advice does not make it fail.

The tests need no screen, but they do need wgpu-native, the dev packages and a Vulkan driver: some of them run the real window loop without showing it. `mesa-vulkan-drivers` includes one that works without a graphics card.

Pull requests run the same check, lint and tests, and build the release archive without publishing it, in [release.yml](.github/workflows/release.yml).

## Release

Every push to `main` replaces the [unstable release](https://github.com/vasilvestre/bloodwork/releases/tag/unstable). A tag makes a stable one:

```sh
git tag v0.1.0 && git push origin v0.1.0
```

The changelog is the list of commit subjects since the last stable tag, so write them for users.

## Add a built-in world

For other colours and words only, [a text file](docs/guide.md#your-own-world) is enough. A built-in world also has its own furniture, costumes and music.

A world is one file that fills the same slots as the others. [src/world_paper.blood](src/world_paper.blood) is a good one to read first. For a world called `Desert`:

1. Create `src/world_desert.blood` with `namespace app` and these functions. Look at [src/world.blood](src/world.blood) for their arguments.

   | Function | Draws |
   |---|---|
   | `desert_skin` | the colours of the room, dark and light |
   | `desert_words` | its name, its boss, and what it says when someone is fired or hired |
   | `desert_walls` | everything on the two back walls |
   | `desert_boss` | you |
   | `desert_head`, `desert_body` | what agents wear |
   | `desert_piece` | furniture for the free areas, four kinds |
   | `desert_keepsake` | the small object beside each desk area, six kinds |
   | `desert_totem` | what stands in place of the arcade cabinet |
   | `desert_kitchen`, `desert_door`, `desert_plant`, `desert_lowtable` | those parts of the room |

   From `desert_piece` down, a function returns `false` to keep the plain furniture, so you can start with that.

2. In `src/world.blood`, add `Desert` to `World` and to `WORLDS`, before `Multiverse`, which stays last. Then add a line for it in each `match`. They end with `_`, so the compiler does not tell you which one you forgot.

3. In `src/music.blood`, give it a score in `score_of`, and raise `MUSIC_VERSION`. Tunes are saved under the number of the world, so an old file would play for the wrong one. Only use melodies in the public domain, or your own.

4. In `src/world_tests.blood`, change the `8` and the positions that assume eight worlds. The one in `src/own_world_tests.blood` that expects your own worlds to start on the second page needs a look too. Then run `blood test -k world`. These tests draw every world in every room size, in dark and light, and fail if a room takes 12000 triangles or more.

5. Add its name to [docs/guide.md](docs/guide.md#worlds-and-music) and to [docs/worlds/neon.world](docs/worlds/neon.world).

The name is what gets saved in `~/.config/work-os/world`, so it must differ from the others, and changing it later resets the people who use it. Keep parodies affectionate, and draw them from scratch.
