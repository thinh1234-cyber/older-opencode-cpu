#!/usr/bin/env bash
set -euo pipefail

recipe=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
work=${1:?Usage: prepare-opencode.sh /path/to/new-build-directory}
test "$(bun --version)" = 1.4.2
mkdir -- "$work"
git clone --depth 1 --branch v2.1.2 https://github.com/anomalyco/opencode.git "$work/opencode"
test "$(git -C "$work/opencode" rev-parse HEAD)" = a517687fde98a7329ada3ae644a01a9fc6c4e99e
git -C "$work/opencode" apply "$recipe/patches/opencode.patch"
cd -- "$work/opencode"
bun install --frozen-lockfile --ignore-scripts
