#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0

artifact=$(cd -- "${1:-.}" && pwd -P)
binary="$artifact/opencode"
(
  cd -- "$artifact"
  sha256sum --check --strict SHA256SUMS
)
version=$(BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false \
  OPENCODE_DISABLE_AUTOUPDATE=1 timeout 60 "$binary" --version)
test "$version" = 'opencode v2.1.2'

bin_dir="$HOME/.local/bin"
mkdir -p -- "$bin_dir"
launcher="$bin_dir/opencode"
tmp=$(mktemp -- "$bin_dir/.opencode.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
{
  printf '%s\n' '#!/usr/bin/env bash'
  printf '%s\n' 'export OPENCODE_DISABLE_AUTOUPDATE=1'
  printf '%s\n' 'export BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false'
  printf 'exec %q "$@"\n' "$binary"
} > "$tmp"
chmod 755 "$tmp"

if [[ ! -L "$launcher" && -x "$launcher" && -f "$launcher" ]] && cmp -s -- "$launcher" "$tmp"; then
  printf 'Launcher is current: %s\n' "$launcher"
  exit 0
fi

if [[ -e "$launcher" || -L "$launcher" ]]; then
  if [[ ! -f "$launcher" && ! -L "$launcher" ]]; then
    printf 'Refusing to replace a non-file launcher: %s\n' "$launcher" >&2
    exit 1
  fi
  backup=$(mktemp -d -- "$bin_dir/opencode-backup.XXXXXX")
  cp -a -- "$launcher" "$backup/opencode"
  printf 'Backup: %s/opencode\n' "$backup"
fi

mv -T -- "$tmp" "$launcher"
printf 'Installed launcher: %s\n' "$launcher"
