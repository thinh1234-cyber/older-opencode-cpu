#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0

recipe=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=${1:?Usage: build-ssse3.sh /path/to/build-directory}
work=$(cd -- "$work" && pwd)
jobs=${BUILD_JOBS:-2}
export CMAKE_BUILD_PARALLEL_LEVEL="$jobs"
export BUN_BUILD_CACHE_DIR="$work/cache"
export BUN_CORE2_BUILD=1
export RUSTUP_TOOLCHAIN=nightly-2026-09-15

test "$(bun --version)" = 1.4.4
git clone --depth 1 --branch bun-v1.4.4 https://github.com/oven-sh/bun.git "$work/bun"
test "$(git -C "$work/bun" rev-parse HEAD)" = 38afee6c84fcf48c0edb2466aa4b27d287a59c30
git -C "$work/bun" apply "$recipe/patches/bun.patch" "$recipe/patches/bun-highway-targets.patch"

rustup toolchain install "$RUSTUP_TOOLCHAIN" --profile minimal --component rust-src
llvm=LLVM-23.1.1-Linux-X64
curl -fsSL --retry 3 "https://github.com/llvm/llvm-project/releases/download/llvmorg-23.1.1/$llvm.tar.xz" -o "$work/llvm.tar.xz"
curl -fsSL --retry 3 "https://archive.ubuntu.com/ubuntu/pool/main/i/icu/libicu70_70.1-2_amd64.deb" -o "$work/icu.deb"
(
  cd "$work"
  sha256sum -c <<'CHECKSUMS'
832aeb58d105de1cabc7b982dd2c65de0610f7377df48ae8fc2dd8e97420a15c  llvm.tar.xz
58a154f6307289813da2276f900498ef536ae7c0522d2cf31a3c3c5cf62dfd9a  icu.deb
CHECKSUMS
)
export BUN_TOOLCHAIN_LLVM="$work/llvm"
mkdir "$BUN_TOOLCHAIN_LLVM"
tar -xJf "$work/llvm.tar.xz" -C "$BUN_TOOLCHAIN_LLVM" --strip-components=1 \
  "$llvm"/bin/{clang,clang-23,clang++,lld,ld.lld,llvm-ar,llvm-ranlib,llvm-objcopy,llvm-strip,llvm-nm,llvm-readobj,llvm-readelf,llvm-objdump,llvm-symbolizer,llvm-profdata} \
  "$llvm/lib/clang/23"
rm "$work/llvm.tar.xz"
dpkg-deb -x "$work/icu.deb" "$work/icu"
export LD_LIBRARY_PATH="$work/icu/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export PATH="$BUN_TOOLCHAIN_LLVM/bin:$PATH"

webkit="$work/bun/vendor/WebKit"
git init "$webkit"
git -C "$webkit" fetch --depth 1 https://github.com/oven-sh/WebKit.git d6375c72affe0f70222cdcb45012b10f0bf3a9d5
git -C "$webkit" checkout --detach FETCH_HEAD
df -h "$work"

(
  cd "$work/bun"
  bun install --frozen-lockfile
  bun scripts/build.ts --profile=release-local --abi=gnu --arch=x64 --build-dir=build/ssse3-gnu "-j$jobs"
)
runtime="$work/bun/build/ssse3-gnu/bun"

(
  export HOME="$work/test-home"
  mkdir "$HOME"
  export XDG_CONFIG_HOME="$HOME/config" XDG_DATA_HOME="$HOME/data"
  export XDG_STATE_HOME="$HOME/state" XDG_CACHE_HOME="$HOME/cache"
  export OPENCODE_DISABLE_AUTOUPDATE=1
  unset LD_LIBRARY_PATH

  cc -O2 -march=core2 "$recipe/tests/isa-probe.c" -o "$work/isa-probe"
  cpu=core2duo,-sse4.1,-sse4.2,-popcnt,-avx
  qemu-x86_64 -cpu "$cpu" "$work/isa-probe" A
  qemu-x86_64 -cpu "$cpu" "$runtime" --version
  timeout 10m qemu-x86_64 -cpu "$cpu" "$runtime" "$recipe/tests/runtime-smoke.mjs"
)

mkdir "$work/runtime"
install -m755 "$runtime" "$work/runtime/bun"
cp "$work/bun/LICENSE.md" "$work/runtime/Bun-LICENSE.md"
