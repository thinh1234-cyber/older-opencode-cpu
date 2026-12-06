<p align="center">
  <strong>English</strong> · <a href="README.vi.md">Tiếng Việt</a> · <a href="README.zh-CN.md">简体中文</a>
</p>

# OpenCode on the Pentium E6700

A source-build recipe for running the OpenCode 2.1.2 CLI and TUI on Linux
x86-64 with a pre-Penryn Intel CPU. The tested Pentium E6700 has SSSE3 and
lacks SSE4.1, SSE4.2, POPCNT and AVX. It runs Linux Mint 22.3 Xfce with
glibc 2.39.

The official baseline binary exited with `SIGILL` on this machine. GDB
identified `popcnt %r12,%r13` as the faulting instruction. The replacement
build uses a Core 2-targeted Bun and JavaScriptCore runtime embedded inside
OpenCode.

## What changed

OpenCode is a terminal application packaged with Bun, which runs its
JavaScript. Some of the instructions in that package are too new for the
Pentium. This project rebuilds Bun and its JavaScript engine for the older
CPU, embeds the replacement in OpenCode, and automates the build and
checks so the Pentium can run the result without compiling it locally.

Two separate crashes were observed. The stock binary hit `POPCNT` before
startup. The rebuilt binary could start but later hit `ROUNDSD`, an SSE4.1
instruction. The launcher keeps the baseline JavaScript compiler available
for the terminal UI and disables two higher optimization tiers, DFG and FTL.

The [architecture guide](docs/architecture.md) traces dependency setup,
native compilation, runtime embedding and the checks on QEMU and real
hardware. It also explains why the CPU target, JIT settings and glibc
requirements are checked separately.

## Results

| Check | Result |
| --- | --- |
| GitHub Actions, Ubuntu 24.04 runner | Bun runtime smoke test and OpenCode version check passed under QEMU Core 2 with SSE4, POPCNT and AVX disabled |
| ELF symbol requirements from the tested run | Bun and OpenCode require up to `GLIBC_2.38` |
| Physical Pentium E6700 | Archive and executable checksums matched. Bun passed Unicode, crypto, compression, JIT, WASM, SQLite, HTTP and subprocess checks |
| OpenCode on the physical Pentium | `--version` returned `opencode v2.1.2`, `--help` succeeded, and the TUI rendered its prompt in an isolated PTY |

**Known issue:** The tested build can still hit `SIGILL` after the TUI
opens on the Pentium. The startup and smoke checks in the table passed.
GDB identified `roundsd`, an SSE4.1 instruction, at the fault address.
The pinned JavaScriptCore x86-64 assembler can emit it on the non-AVX
rounding path. With DFG and FTL disabled, the same binary kept the TUI
open on the physical Pentium for a 100-second PTY check. This is a
runtime workaround and leaves the embedded runtime unchanged.
Provider sessions, tool execution, desktop packaging and other CPU models
are outside the verified scope. [Tested Actions run](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/runs/47548320250)

## Does it apply to other machines?

The **method is reusable**. Inspect the crashing instruction, rebuild the
embedded runtime and its native dependencies for the target CPU, check the
operating system libraries, then test representative tasks on real hardware.

The **binary is validated for one setup**. Other Linux x86-64 PCs with SSSE3
and compatible system libraries are candidates for testing. SSSE3 alone
does not establish compatibility. Native dependencies, generated machine
code and operating system library versions all affect whether it runs.
CPUs without SSSE3, 32-bit systems, Windows, macOS and the OpenCode desktop
app fall outside this build's target. Provider calls and tool execution
still need end-to-end tests even on the E6700.

## Try the build

1. Open a successful run of [Build OpenCode for SSSE3](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/workflows/build-ssse3.yml)
   and download the `opencode-linux-x64-ssse3` artifact. Artifacts expire
   after seven days. Run the workflow again to generate a fresh archive.
2. Extract the downloaded ZIP, then extract its tarball into a dedicated
   directory on the target machine.
3. Check the binaries and run the runtime smoke test before switching
   your launcher.

```bash
mkdir -p "$HOME/.local/share/opencode-ssse3/2.1.2"
tar -xzf opencode-linux-x64-ssse3.tar.gz -C "$HOME/.local/share/opencode-ssse3/2.1.2"
cd "$HOME/.local/share/opencode-ssse3/2.1.2"
bash verify-artifact.sh
```

For the earlier tested artifact, which predates the verification script,
run `sha256sum --check --strict SHA256SUMS` and invoke
`bash /path/to/older-opencode-cpu/scripts/verify-artifact.sh "$PWD"`.

For a local interactive check, use the extracted executable directly:

```bash
BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false \
  OPENCODE_DISABLE_AUTOUPDATE=1 ./opencode --standalone
```

These Bun 1.4.4 settings leave the baseline JIT available. Turning off
all JIT tiers with `BUN_JSC_useJIT=false` prevents OpenTUI from opening
because it uses `bun:ffi`. Disabling the optimizing tiers can reduce
JavaScript performance.

### If the old launcher still crashes

Compare `type -a opencode`, `opencode --version` and
`./opencode --version` from the extracted directory. On the tested
machine the first match was an older executable in `~/.local/bin`.
The extracted executable printed the expected version even while the
existing launcher still crashed.

Once the extracted build passes verification, install its launcher:

```bash
bash install-launcher.sh "$PWD"
hash -r
type -a opencode
opencode --version
```

For an older artifact, run [the install script from the source checkout](scripts/install-launcher.sh)
and pass the extracted directory. It checks the hashes and the version,
backs up the existing `~/.local/bin/opencode` before replacement, and
sets the JIT options above. Make sure `~/.local/bin` appears before any
other OpenCode directory in `PATH`. To roll back, restore the launcher
from the backup path printed by the script.

The launcher points to the directory passed at install time. Keep that
directory at its current path, or rerun the installer after moving and
verifying the files. See [cleanup guidance](docs/cleanup.md).

## Rebuild from source

The [workflow](.github/workflows/build-ssse3.yml) is the reference build.
It runs on Ubuntu 24.04 x86-64 and caches the tested custom Bun runtime
before packaging OpenCode. For a manual build, install the same system
dependencies listed in the workflow, including Rustup, and use a fresh
build directory:

```bash
WORK="$HOME/opencode-ssse3-build"
# With Bun 1.4.2 first on PATH:
bash scripts/prepare-opencode.sh "$WORK"
# Switch PATH to Bun 1.4.4:
bash scripts/build-ssse3.sh "$WORK"
bash scripts/package-ssse3.sh "$WORK"
```

The output is `$WORK/opencode-linux-x64-ssse3.tar.gz`. The build fetches
LLVM 23.1.1 with a checksum check, Rust nightly-2026-09-15 and these
pinned sources:

| Source | Revision |
| --- | --- |
| [OpenCode 2.1.2](https://github.com/anomalyco/opencode/tree/a517687fde98a7329ada3ae644a01a9fc6c4e99e) | `a517687fde98a7329ada3ae644a01a9fc6c4e99e` |
| [Bun 1.4.4](https://github.com/oven-sh/bun/tree/38afee6c84fcf48c0edb2466aa4b27d287a59c30) | `38afee6c84fcf48c0edb2466aa4b27d287a59c30` |
| [WebKit / JavaScriptCore](https://github.com/oven-sh/WebKit/tree/d6375c72affe0f70222cdcb45012b10f0bf3a9d5) | `d6375c72affe0f70222cdcb45012b10f0bf3a9d5` |

## Compatibility patches

- [Bun and WebKit](patches/bun.patch) opt into `-march=core2` with
  `BUN_CORE2_BUILD=1`, pass the target through the build configuration
  and select SSSE3 defilters in libspng. The patch also carries forward
  musl sysroot handling from the earlier recipe.
- [Highway](patches/bun-highway-targets.patch) excludes SSE4 and newer
  targets from the opt-in Linux x86-64 glibc build.
- [OpenCode](patches/opencode.patch) embeds the runtime passed through
  `BUN_COMPILE_EXECUTABLE_PATH`. The package build skips the browser UI
  assets and includes the terminal UI.

The recipe builds on [JoeJoeflyn/opencode-core2](https://github.com/JoeJoeflyn/opencode-core2)
and its earlier Penryn work. This project adapts it for an E6700 without
SSE4.1 and adds a hosted build, artifact checks and physical validation.
See [NOTICE.md](NOTICE.md) for attribution and component licensing.
