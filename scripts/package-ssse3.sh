#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0

recipe=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=${1:?Usage: package-ssse3.sh /path/to/build-directory}
work=$(cd -- "$work" && pwd)
runtime="$work/runtime/bun"
test "$(bun --version)" = 1.4.4
test -x "$runtime"
test "$(git -C "$work/opencode" rev-parse HEAD)" = a517687fde98a7329ada3ae644a01a9fc6c4e99e

(
  cd "$work/opencode"
  OPENCODE_VERSION=2.1.2 BUN_COMPILE_EXECUTABLE_PATH="$runtime" \
    bun packages/cli/script/build.ts --target=opencode-linux-x64 \
      --skip-install --skip-web-ui --outdir="$work/opencode-dist"
)
cli="$work/opencode-dist/cli-linux-x64/bin/opencode"
(
  unset LD_LIBRARY_PATH
  export HOME="$work/opencode-test-home"
  mkdir "$HOME"
  export XDG_CONFIG_HOME="$HOME/config" XDG_DATA_HOME="$HOME/data"
  export XDG_STATE_HOME="$HOME/state" XDG_CACHE_HOME="$HOME/cache"
  export OPENCODE_DISABLE_AUTOUPDATE=1
  export BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false
  timeout 2m qemu-x86_64 -cpu core2duo,-sse4.1,-sse4.2,-popcnt,-avx "$cli" --version
)

dist="$work/artifact"
mkdir "$dist"
install -m755 "$runtime" "$cli" "$dist/"
cp "$recipe/LICENSE" "$recipe/NOTICE.md" "$recipe/tests/runtime-smoke.mjs" "$dist/"
cp "$recipe/scripts/verify-artifact.sh" "$recipe/scripts/install-launcher.sh" "$dist/"
cp "$work/runtime/Bun-LICENSE.md" "$dist/"
cp "$recipe/licenses/opencode-MIT.txt" "$dist/"
(
  cd "$dist"
  for binary in bun opencode; do
    readelf --dynamic --version-info "$binary" > "$binary.elf.txt"
    max_glibc=$(awk '/Name: GLIBC_[0-9]/ {print $3}' "$binary.elf.txt" | sort -V | tail -n1)
    echo "$binary requires up to ${max_glibc:?Missing glibc version requirements}"
    test "$(printf '%s\n' GLIBC_2.39 "$max_glibc" | sort -V | tail -n1)" = GLIBC_2.39
  done
  sha256sum bun opencode > SHA256SUMS
  tar -czf "$work/opencode-linux-x64-ssse3.tar.gz" .
)
