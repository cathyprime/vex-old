# vex

A text editor written in [D](https://dlang.org/), built using [SDL3](https://www.libsdl.org/)

[![](https://git.cathy64.cc/cathy64_t/vex/actions/workflows/build-linux.yml/badge.svg?branch=main&preset=build&label=Linux+Build)](https://git.cathy64.cc/cathy64_t/vex/actions?workflow=build-linux.yml)
[![](https://git.cathy64.cc/cathy64_t/vex/actions/workflows/build-windows.yml/badge.svg?branch=main&preset=build&label=Windows+Build)](https://git.cathy64.cc/cathy64_t/vex/actions?workflow=build-windows.yml)
[![](https://git.cathy64.cc/cathy64_t/vex/actions/workflows/build-macos.yml/badge.svg?branch=main&preset=build&label=MacOS+Build)](https://git.cathy64.cc/cathy64_t/vex/actions?workflow=build-macos.yml)

## Requirements

- A D compiler — [LDC](https://github.com/ldc-developers/ldc) (`ldc2`) is the supported toolchain.
- [DUB](https://dub.pm/) (ships with most D installs).
- [CMake](https://cmake.org/) ≥ 3.24 — builds the bundled third-party libraries.
- A C/C++ toolchain.
- Vulkan and Freetype development libraries available to CMake's `find_package`.

The third-party build fetches and statically links **SDL3** (release 3.4.4) via CMake
`FetchContent`, so no system SDL is required.

## License

GNU Affero General Public License v3.0 or later (AGPL-3.0-or-later) © cathy64_t.
See [LICENSE](LICENSE).
