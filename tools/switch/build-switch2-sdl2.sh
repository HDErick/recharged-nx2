#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
dep="$root/build/switch2-deps"
src="$dep/sdl2-audout"
pin=371ccb8dad5a274e01eabd863cd42d75ce89db54
patch="$root/tools/switch/sdl2-switch2.patch"

if [ ! -d "$src/.git" ]; then
    git -c advice.detachedHead=false clone --depth=1 --no-tags --revision="$pin" \
        https://github.com/devkitPro/SDL.git "$src"
fi
if [ "$(git -C "$src" rev-parse HEAD)" != "$pin" ]; then
    echo "Expected SDL2 audout commit $pin in $src" >&2
    exit 1
fi
if ! git -C "$src" apply --reverse --check "$patch" 2>/dev/null; then
    git -C "$src" apply "$patch"
fi

# Recharged owns the Vulkan window through its SDL3 compatibility layer.
# SDL2 audio on AArch64 requires CPU detection to select the NEON converters.
cmake -S "$src" -B "$dep/sdl2-audout-build" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="${DEVKITPRO:?}/libounce/cmake/Switch2.cmake" \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$dep/prefix-audout" \
    -DSDL_SHARED=OFF -DSDL_TEST=OFF -DSDL_TESTS=OFF -DSDL_VIDEO=OFF -DSDL_PTHREADS=ON \
    -DSDL_CPUINFO=ON -DSDL_OPENGL=OFF -DSDL_OPENGLES=OFF -DSDL_VULKAN=OFF
cmake --build "$dep/sdl2-audout-build" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-6}"
cmake --install "$dep/sdl2-audout-build"
