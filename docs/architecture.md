# Architecture and compatibility

## Build and execution paths

```mermaid
flowchart LR
    A["OpenCode 2.1.2 source"] --> B["Install locked dependencies with Bun 1.4.2"]
    C["Pinned Bun and WebKit sources"] --> D["Apply Core 2 patches and compile with LLVM / Rust"]
    D --> E["Run Bun smoke tests under QEMU Core 2"]
    E --> F["Cache the tested Bun executable"]
    B --> G["Compile OpenCode using Bun 1.4.4"]
    F -->|"BUN_COMPILE_EXECUTABLE_PATH"| G
    G --> H["Check version and ELF compatibility, package artifact"]
    H --> I["Checksum and install on Pentium E6700"]
    I --> J["Launch with baseline JIT and DFG / FTL disabled"]
```

## Three compatibility boundaries

| Boundary | Failure or constraint | Project change |
| --- | --- | --- |
| CPU instructions in native code | GDB caught `POPCNT` during startup of the stock baseline executable. The E6700 supports SSSE3 and lacks SSE4.1, SSE4.2, POPCNT and AVX. | The Linux x86-64 opt-in compiler target switches from `-march=nehalem` to `-march=core2`. libspng uses its SSSE3 defilters. The glibc build also disables Highway's SSE4 and newer targets under this opt-in configuration. |
| CPU instructions generated at run time | After the rebuilt executable opened the TUI, GDB caught an illegal `ROUNDSD` instruction. The pinned JavaScriptCore assembler has a non-AVX rounding path that emits this SSE4.1 instruction. Compiler target flags alone cannot constrain instructions that a JIT emits. | The launcher sets `BUN_JSC_useDFGJIT=false` and `BUN_JSC_useFTLJIT=false`. The baseline JIT stays available. Disabling all JIT tiers was tested and caused OpenTUI initialization to fail because it uses `bun:ffi`. The launcher workaround leaves the rounding emitter unchanged. |
| Linux binary and library compatibility | A compatible CPU can still fail to load an executable if its system libraries lack required symbols. | The workflow builds on Ubuntu 24.04 and checks the highest required glibc symbol for both executables against `GLIBC_2.39`. The hardware-tested artifacts required up to `GLIBC_2.38`. The target used glibc 2.39. Other ELF dependencies still need to be checked on the target distro. |

## What is built and distributed

1. [Prepare OpenCode](../scripts/prepare-opencode.sh) checks out a pinned source revision, applies the packaging patch and uses Bun **1.4.2** for the frozen dependency install. A CI run that tried Bun 1.4.4 at this stage failed to apply the upstream Photon package patch.
2. [Build Bun](../scripts/build-ssse3.sh) checks out pinned Bun **1.4.4** and WebKit revisions, validates the LLVM and ICU toolchain downloads, and builds the local JavaScriptCore and Bun runtime. The workflow caches the tested executable before moving to OpenCode packaging.
3. [Package OpenCode](../scripts/package-ssse3.sh) uses Bun **1.4.4** for compilation and bytecode and supplies the custom executable through `BUN_COMPILE_EXECUTABLE_PATH`. The resulting artifact contains the terminal application, Bun, checksums, ELF reports, license notices and the target verification and installer scripts. The build omits embedded browser UI assets.
4. [Install the launcher](../scripts/install-launcher.sh) verifies the hashes and executable version, backs up an existing launcher, and writes a launcher pointing to the verified binary. It sets the JIT options and disables automatic updates so the tested binary remains selected.

## What the checks cover

- The QEMU job masks SSE4.1, SSE4.2, POPCNT and AVX. A compiled SSSE3 probe and Bun smoke test run there before OpenCode packaging. The packaged CLI also runs a version check under that CPU model.
- The hardware checks verified the archive and binaries, ran the Bun tests, ran the OpenCode version and help commands, and opened the TUI. A follow-up A/B check reproduced the default configuration's crash and saw the workaround keep the TUI open for 100 seconds on the E6700. These checks do not establish full provider, tool or long-session coverage.
- To test another machine, record its CPU flags, OS, glibc and needed ELF libraries. Verify checksums, run the smoke test and launcher, then test real prompts and tools. To port a newer upstream release, review native build flags, dependency patches, JavaScriptCore behavior and the host Bun version before replacing the known-working launcher.

See the [hardware-tested run](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/runs/47548320250), the [workflow](../.github/workflows/build-ssse3.yml) and [upstream attribution](../NOTICE.md).
