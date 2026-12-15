# Recharged NX — Mario Strikers Charged

[![Nintendo Switch](https://img.shields.io/badge/Nintendo%20Switch-Homebrew%20(Deko3D)-E60012?style=for-the-badge&logo=nintendoswitch&logoColor=white)](docs/SWITCH.md)
[![Offline 60 FPS](https://img.shields.io/badge/Build-Offline%2060%20FPS%20(Stock%20Clocks)-2EA44F?style=for-the-badge)](docs/SWITCH.md)
[![License CC0 1.0](https://img.shields.io/badge/license-CC0%201.0-lightgrey?style=for-the-badge)](LICENSE)

**Mario Strikers Charged natively on Nintendo Switch (Homebrew / CFW).**  
Based on [**previouslevelgames/recharged**](https://github.com/previouslevelgames/recharged), featuring the native **Deko3D** graphics backend and **60 FPS** optimizations by [**markaurel13**](https://github.com/markaurel13).

> [!NOTE]
> **Why this Offline 60 FPS version exists:**  
> Several of my key optimizations that make the Switch version run at **60 FPS on stock clocks** touch shared code used by all platforms (PC, Steam Deck, macOS, Switch). To avoid risking cross-platform rollback netcode or online desyncs before Online is ready, those optimizations had to be removed from the upstream **`previouslevelgames/recharged`** repository. As a result, **the `previouslevelgames/recharged` Switch build runs at ~20–30 FPS** until each optimization can be tested one by one in Switch-vs-PC online matches, which will take months.  
> **This `markaurel13/recharged_nx` Offline version keeps all of my 60 FPS optimizations intact**, so Switch players get **full 60 FPS performance** today without waiting.

This is **not an emulator**: the game's reconstructed C++ source from [mscharged-decomp](https://github.com/yannicksuter/mscharged-decomp) is compiled natively for `aarch64` (Horizon OS) with a native **Deko3D** backend (`uam` + `SPIRV-Cross`).

<p align="center">
  <img src="docs/images/match.jpg" width="840" alt="Mario starts his Super Ability during a match at Bowser Stadium">
</p>

> [!IMPORTANT]
> **The downloads contain no game files.** You need your own, legally obtained copy of the game as an `.iso`, `.rvz` or `.wbfs` disc image: USA (`R4QE01`, revision 1), Europe (`R4QP01`, revision 1 or 2), Japan (`R4QJ01`) or Korea (`R4QK01`). This project cannot help you obtain one.

## Building for Nintendo Switch 2

This fork adds a `switch2` preset for devkitA64 and libounce. It runs at
1920×1080 in handheld and docked modes, uses Drako3D for the Tegra T239 GPU,
and plays 48 kHz stereo audio through Horizon's `audout` service. The Switch 2
build is based on [markaurel13's `nx-60fps-custom` branch][nx-custom]
and uses its shared game optimizations. The Deko3D features below apply
to the original Nintendo Switch build.

[nx-custom]: https://github.com/markaurel13/recharged_nx/tree/nx-60fps-custom

### Requirements

- devkitPro with devkitA64 and the [ounce-devkit](https://github.com/ouncebrew/ounce-devkit).
  Check that `$DEVKITPRO/libounce/cmake/Switch2.cmake` exists.
- An Ampere build of [Drako3D][drako3d] with the VI2 presentation fixes
  used by the [BO2 Switch port][bo2-nx]. Set the header directory and archive
  path in the configure command below.
- The **Mesa 26.2.7 Switch 2 Horizon SDK** distribution that includes
  `include/uam2rt.h` and `lib/libuam2rt.a` under
  `opt/devkitpro/portlibs/switch2`. The UAM2 runtime compiles shaders on the
  console and the renderer uses Ampere-specific shader cache keys.
- Switch portlibs for bzip2, liblzma, zlib, zstd and Expat. With devkitPro's
  package manager these are `switch-bzip2`, `switch-liblzma`, `switch-zlib`,
  `switch-zstd` and `switch-expat`.
- Bash, Git 2.49 or newer, CMake 3.25 or newer, Ninja, Python 3.10 or newer,
  Make, Tcl (`tclsh`) and a host C compiler for SQLite's code generator.
  On Windows, use the devkitPro MSYS2 shell with its MSYS CMake and Ninja.

### Configure and build

```bash
git clone --branch nx-60fps-custom https://github.com/HDErick/recharged-nx2.git
cd recharged-nx2

export DEVKITPRO="${DEVKITPRO:-/opt/devkitpro}"
mesa_sdk=/path/to/mesa-26.2.7-switch2-horizon-sdk/opt/devkitpro/portlibs/switch2
drako_include=/path/to/drako3d/include
drako_archive=/path/to/ampere/libdrako3d.a
host_cc=$(command -v gcc)

# MSYS2 needs this to export the pinned zstd source tree's symlinks.
if [ -n "${MSYSTEM:-}" ]; then export MSYS=winsymlinks:sys; fi

python3 tools/setup_dependencies.py --switch --shallow
bash tools/switch/build-switch2-sdl2.sh

cmake --preset switch2 \
  -DMSCHARGED_SWITCH_DRAKO3D_INCLUDE_DIR="$drako_include" \
  -DMSCHARGED_SWITCH_DRAKO3D_LIBRARY="$drako_archive" \
  -DMSCHARGED_SWITCH_UAM2_DIR="$mesa_sdk" \
  -DMSCHARGED_SWITCH_ICON="$PWD/icon.jpg" \
  -DMSCHARGED_SQLITE_HOST_CC="$host_cc" \
  -DCMAKE_NINJA_FORCE_RESPONSE_FILE=ON
cmake --build --preset switch2 --parallel 8
```

In MSYS2, write Windows paths as `/c/...` or `/f/...`. Set `host_cc` to a
native Windows GCC path if you use a separate host toolchain. CMake finds
`tclsh` and `make` on `PATH`. You can also point `MSCHARGED_SQLITE_TCLSH` and
`MSCHARGED_SQLITE_MAKE` at their full paths.

If you build liblzma yourself, use the libounce toolchain and pass
`-DLIBLZMA_INCLUDE_DIR=/path/to/include` and
`-DLIBLZMA_LIBRARY=/path/to/lib/liblzma.a` to the Recharged configure step.

The SDL2 helper builds the pinned `audout` backend under
`build/switch2-deps/prefix-audout`. Keep `SDL_CPUINFO=ON` when supplying your
own build through `MSCHARGED_SWITCH2_SDL2_PREFIX`. SDL2 uses CPU feature
detection to select the ARM sample converters. The Switch 2 preset embeds
this fork's root `icon.jpg`. To override it, pass a 256×256 JPEG to
`MSCHARGED_SWITCH_ICON`.

For a Vulkan build, use a separate build directory, set
`-DMSCHARGED_SWITCH_DRAKO3D=OFF`, and pass the NVK SDK prefix via
`-DMSCHARGED_SWITCH_NVK_DIR`.

### Install on the SD card

Copy `build/switch2/recharged.nro` and the `build/switch2/assets/` folder into
`/switch/recharged/`. Copy your own Wii disc image to `/switch/recharged/game/`
and start Recharged from the Homebrew Menu in title mode under kaiHEN.
The session log is at `/switch/recharged/logs/recharged.log`.

A fresh Switch 2 config targets 120 FPS with Performance mode and software
VSync off. Drako3D requests the highest refresh rate supported by the display
and uses VRR where available. To update an existing `recharged.ini`, set
`frame_rate = 120`, `vsync = false`, and `performance_mode = false` in its
`[display]` section.

Press **L + R + D-pad Down** in-game to toggle the performance overlay for the
current session. For a persistent setting, set `fps_overlay = true` under
`[display]`. Set `fps_overlay_corner` to `top-right`, `top-left`, `bottom-right`
or `bottom-left` to choose its position.

[drako3d]: https://github.com/ouncebrew/drako3d
[bo2-nx]: https://github.com/HDErick/bo2-switch-port/tree/NX

## Nintendo Switch highlights

- **Native Deko3D GPU Backend**: Built directly on `libdeko3d`, `uam`, and `SPIRV-Cross` with a pre-warmed persistent SQLite pipeline cache (eliminating shader stutter during matches).
- **60 FPS Performance at Stock Clocks (Offline Build)**:
  - Includes all Switch-tuned optimizations (GX FIFO/display-list fast paths, lock-free frame allocation, shared memory/host metadata caches, DSP/interrupt paths, `-O2`/`-O3` game-code flags, fast THP movie decoding, and multi-core `aarch64` scheduling) — no overclock required.
  - Optional `performance_mode` in `recharged.ini` for smooth 60 FPS in heavy 4-player stadiums.
- **Native Switch Controls & Multiplayer**:
  - Supports Handheld mode (720p), Docked mode (1080p), Pro Controllers, Dual Joy-Cons, and **single horizontal Joy-Cons** for local 4-player multiplayer.
  - Automatically suppresses attached Handheld Joy-Cons when an external controller is connected.
  - **Mega Strike Defence Boost**: Stick pointer speed increases (`1.5x`) automatically while defending Mega Strikes during active matches.
- **Full Game + Extras**: All four regions (`US`, `EU`, `JP`, `KR`), all game modes, optional tweaks, bug fixes, and Dolphin-compatible texture packs.

## Installation (Nintendo Switch)

1. Download the latest `recharged-nx-switch-aarch64.zip` from [**Releases**](https://github.com/markaurel13/recharged_nx/releases).
2. Unpack the archive to the **root** of your Switch SD card. This creates `/switch/recharged/` with `recharged.nro`.
3. Copy your legally dumped game image (`.rvz`, `.wbfs`, or `.iso`) into **`/switch/recharged/game/`** (FAT32 holds files up to 4 GB, so `.rvz` or `.wbfs` fits on FAT32; `.iso` requires exFAT or a split `.wbfs`/`.wbf1`).
4. Launch **Recharged** from the Homebrew Menu in **title mode** (hold **R** while starting any game from the HOME Menu — Album mode does not have enough RAM).

> [!TIP]
> Press **`L + R + D-Pad Down`** in-game to toggle the live Switch FPS / performance overlay.

## Documentation

| Switch & Playing | Technical |
| --- | --- |
| [Nintendo Switch guide](docs/SWITCH.md) | [Architecture](docs/ARCHITECTURE.md) |
| [Features and controls](docs/FEATURES.md) | [Building from source](docs/BUILDING.md) |
| [Settings (`recharged.ini`)](docs/SETTINGS.md) | [Dependencies](extern/README.md) |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | [Licenses](LICENSES/README.md) |

## Credits

- **Original Project & Nintendo Switch Port**: [**previouslevelgames/recharged**](https://github.com/previouslevelgames/recharged)
- **Deko3D Backend, 60 FPS Switch Optimizations & Custom Offline Build**: [**markaurel13**](https://github.com/markaurel13)
- **Game Decompilation**: [mscharged-decomp](https://github.com/yannicksuter/mscharged-decomp) ([Jasu14](https://github.com/Jasu14), [vZylev](https://github.com/vZylev), [GoldenPalazzo](https://github.com/GoldenPalazzo))
- **Platform & Graphics**: [Aurora](https://github.com/encounter/aurora), [Dawn](https://dawn.googlesource.com/dawn), [devkitPro / libnx / deko3d / uam](https://devkitpro.org/), [SPIRV-Cross](https://github.com/KhronosGroup/SPIRV-Cross), [SDL](https://libsdl.org), [Dear ImGui](https://github.com/ocornut/imgui), [nod](https://github.com/encounter/nod)

## License

Original Recharged code, tools and documentation use [CC0 1.0 Universal](LICENSE). Third-party libraries and dependencies retain their respective licenses; see [LICENSES/README.md](LICENSES/README.md).

Mario Strikers Charged was developed by Next Level Games and published by Nintendo. Recharged is an unofficial fan project, unaffiliated with either company. No game files are included or distributed.
