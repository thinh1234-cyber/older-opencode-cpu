#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0

artifact=${1:-.}
cd -- "$artifact"
sha256sum --check --strict SHA256SUMS

profile=$(mktemp -d)
trap 'rm -rf -- "$profile"' EXIT
export HOME="$profile"
export XDG_CONFIG_HOME="$profile/config" XDG_DATA_HOME="$profile/data"
export XDG_STATE_HOME="$profile/state" XDG_CACHE_HOME="$profile/cache"
export OPENCODE_DISABLE_AUTOUPDATE=1

bun_version=$(timeout 60 ./bun --version)
printf 'Bun %s\n' "$bun_version"
test "$bun_version" = 1.4.4
timeout 300 ./bun ./runtime-smoke.mjs
export BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false
opencode_version=$(timeout 60 ./opencode --version)
printf '%s\n' "$opencode_version"
test "$opencode_version" = 'opencode v2.1.2'
timeout 60 ./opencode --help >/dev/null
