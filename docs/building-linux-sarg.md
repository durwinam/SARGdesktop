# Building SARG Desktop on Linux without Docker

This guide is for development builds of SARG Desktop. It does not use Docker and does not use Telegram Desktop's private production release script or private signing infrastructure.

## Iran network note
No installer can guarantee that GitHub, Telegram endpoints, or every third-party dependency is reachable from every Iranian VPS/network. Docker is not required for this native build. If upstream Git hosts or package registries are unreachable, configure a trusted Git mirror or pre-populated dependency cache. Keep TLS validation enabled and verify downloaded sources. Do not use random mirrors for cryptographic dependencies.

## Host
Use a clean Ubuntu 24.04 x86_64 build machine with adequate RAM and disk. Desktop compilation is resource-intensive; a small production VPS is usually unsuitable as a build host.

## Dependencies
Install the compiler/build tools and the exact Qt development dependencies required by this SARG source revision. The project uses a versioned Qt configuration; do not assume an arbitrary system Qt version is ABI-compatible.

```bash
sudo apt update
sudo apt install -y git git-lfs build-essential clang cmake ninja-build python3 python3-pip python3-venv pkg-config nasm yasm libgl1-mesa-dev libxkbcommon-dev libxkbcommon-x11-0 libxcb-cursor0 libxcb-xinerama0 libxcb-xkb1 libxcb-keysyms1 libxcb-render-util0 libxcb-icccm4 libxcb-image0 libxcb-randr0 libxcb-shape0 libxcb-sync1 libxcb-xfixes0 libxcb-xinput0 libxcb-util1 libx11-xcb-dev libxcb1-dev libx11-dev libxext-dev libxrender-dev libxrandr-dev libxi-dev libxfixes-dev libxcomposite-dev libxcursor-dev libxdamage-dev libxinerama-dev libfontconfig1-dev libfreetype6-dev libssl-dev libdbus-1-dev libpulse-dev libasound2-dev libwayland-dev
```

Install any additional packages reported by CMake configure using trusted Ubuntu repositories.

## Clone source and submodules
```bash
git clone --branch sarg/foundation-iran-economy --recurse-submodules https://github.com/durwinam/SARGdesktop.git
cd SARGdesktop
git submodule update --init --recursive
```

If submodule access is blocked, use a trusted Git mirror by configuring URL rewrite rules for affected upstream hosts, or populate the submodule cache from a trusted connected machine. Do not remove `.gitmodules` or replace dependencies with unverified binaries.

## Configure and build
Use the repository's CMake configuration script, not the upstream Docker-only `Telegram/build/prepare/linux.sh` helper:

```bash
python3 Telegram/build/prepare/prepare.py
cmake -S . -B out -G Ninja -DTDESKTOP_API_ID=YOUR_API_ID -DTDESKTOP_API_HASH=YOUR_API_HASH
cmake --build out --config Release --parallel 2
```

Obtain your own API credentials from my.telegram.org and keep them out of Git. If configure reports missing options or incompatible Qt, stop and follow errors for this exact source revision; do not use private production packaging scripts. Output is written under `out`.

## Limitations
This source-level recipe must be validated on the target Ubuntu image before it is advertised as a supported release process. It cannot restore Telegram connectivity if the ISP or upstream network blocks Telegram. For reproducible release builds, pin compiler, Qt package set, CMake/Ninja versions, every submodule commit, and archive hashes.
