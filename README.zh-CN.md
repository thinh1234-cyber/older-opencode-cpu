<p align="center">
  <a href="README.md">English</a> · <a href="README.vi.md">Tiếng Việt</a> · <strong>简体中文</strong>
</p>

# 在 Pentium E6700 上运行 OpenCode

本项目为一台运行 Linux Mint 22.3 Xfce、使用 glibc 2.39 的 **Pentium E6700** 构建 OpenCode 2.1.2 命令行和终端界面。该处理器支持 SSSE3，但缺少 SSE4.1、SSE4.2、POPCNT 和 AVX。

## 项目做了什么？

OpenCode 是在终端里使用的应用，打包时会内置用于运行 JavaScript 的 Bun。官方 baseline 二进制在测试机上执行 `POPCNT` 时，处理器无法识别该指令，Linux 因此以 `SIGILL`（非法指令）终止了程序。本项目按 Core 2 的指令集重新构建 Bun 和 JavaScriptCore，再把这个运行时嵌入 OpenCode。GitHub Actions 自动完成构建和打包，旧机器可以直接下载产物进行验证。

重新构建后，界面可以启动，但仍曾在执行 SSE4.1 的 `ROUNDSD` 指令时崩溃。现在的启动脚本保留终端界面所需的基础 JIT，并关闭 DFG 和 FTL 两个高级优化层。这可能降低部分 JavaScript 任务的性能。

## 三层兼容性

| 层面 | 技术调整 |
| --- | --- |
| 预编译机器码 | 在 Linux x86-64 上设置 `BUN_CORE2_BUILD=1` 后，编译目标从 `-march=nehalem` 改为 `-march=core2`。libspng 使用 SSSE3 滤波路径，glibc 构建还会排除 Highway 的 SSE4 和更新指令集目标。 |
| 运行时生成的机器码 | 编译器参数无法约束 JIT 生成的指令。GDB 在界面启动后捕获到 `ROUNDSD`。启动脚本关闭 DFG 和 FTL，保留 `bun:ffi` 所需的基础 JIT。当前方案未修改 JavaScriptCore 的舍入指令生成器。 |
| Linux 系统库 | 工作流使用 `readelf` 检查两个二进制所需的 glibc 符号版本是否超过 2.39。已测试产物最高要求 2.38。换用其他发行版时仍需核对 ELF 依赖。 |

CI 使用 Bun 1.4.2 按锁文件安装 OpenCode 依赖，使用 Bun 1.4.4 编译并生成字节码，再通过 `BUN_COMPILE_EXECUTABLE_PATH` 嵌入为 Core 2 构建的运行时。打包前通过 QEMU 验证指令集，在真实机器上继续验证校验和、启动和界面行为。[构建流程图和技术说明（英文）](docs/architecture.md)

## 验证结果

| 环境 | 结果 |
| --- | --- |
| GitHub Actions 和 QEMU 模拟的 Core 2 | 禁用 SSE4、POPCNT 和 AVX 后，Bun 通过冒烟测试，OpenCode 正常输出版本。 |
| 二进制检查 | 已测试产物中，Bun 和 OpenCode 所需的最高 glibc 符号版本是 `GLIBC_2.38`。 |
| 真实 Pentium E6700 | 校验和一致。Bun 通过 Unicode、加密、压缩、JIT、WASM、SQLite、HTTP 和子进程测试。OpenCode 的 `--version` 和 `--help` 正常，终端界面成功显示。 |
| 真实 Pentium E6700，使用调整后的启动选项 | 终端界面在 100 秒的伪终端测试中未再次崩溃。 |

以上结果覆盖启动和表中列出的测试。与模型服务商进行完整对话、在 OpenCode 中运行工具以及长期稳定性仍需验证。 [已验证的构建记录](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/runs/47548320250)

## 下载并试运行

在 [GitHub Actions](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/workflows/build-ssse3.yml) 的成功记录中下载 `opencode-linux-x64-ssse3`。产物保留七天，过期后可重新运行工作流。解压 ZIP 后，在含有 tarball 的目录执行：

```bash
mkdir -p "$HOME/.local/share/opencode-ssse3/2.1.2"
tar -xzf opencode-linux-x64-ssse3.tar.gz -C "$HOME/.local/share/opencode-ssse3/2.1.2"
cd "$HOME/.local/share/opencode-ssse3/2.1.2"
bash verify-artifact.sh
```

直接运行解包后的程序，确认终端界面可以启动：

```bash
BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false \
  OPENCODE_DISABLE_AUTOUPDATE=1 ./opencode --standalone
```

OpenTUI 通过 `bun:ffi` 调用本地库，因此需要基础 JIT。设置 `BUN_JSC_useJIT=false` 会关闭所有 JIT 层，导致界面无法启动。验证通过后可以安装启动脚本：

```bash
bash install-launcher.sh "$PWD"
hash -r
type -a opencode
opencode --version
```

安装脚本会检查校验和及版本，备份现有启动脚本，再指向新二进制。如果 `opencode` 仍然崩溃，而 `./opencode --version` 正常，使用 `type -a opencode` 查看 shell 优先选择的路径，并让 `~/.local/bin` 排在旧安装目录之前。较早的产物可使用仓库中的[验证脚本](scripts/verify-artifact.sh)和[安装脚本](scripts/install-launcher.sh)，并将解包目录作为参数。参见[清理指南](docs/cleanup.md)。

## 从源码构建

使用 Ubuntu 24.04 x86-64 构建主机，安装 [工作流](.github/workflows/build-ssse3.yml) 中列出的系统依赖和 Rustup，并选择一个新的构建目录：

```bash
WORK="$HOME/opencode-ssse3-build"
# 先将 Bun 1.4.2 放到 PATH 前面：
bash scripts/prepare-opencode.sh "$WORK"
# 再切换到 Bun 1.4.4：
bash scripts/build-ssse3.sh "$WORK"
bash scripts/package-ssse3.sh "$WORK"
```

输出文件为 `$WORK/opencode-linux-x64-ssse3.tar.gz`。构建固定了 OpenCode 2.1.2、Bun 1.4.4 和 WebKit/JavaScriptCore 的源码版本，并使用 LLVM 23.1.1 与 Rust nightly-2026-09-15。补丁选择 `-march=core2`，为 libspng 启用 SSSE3 路径，在此配置中排除 Highway 的更新指令集目标，并让 OpenCode 嵌入重建后的 Bun。参见[固定版本和补丁](README.md#rebuild-from-source)。

## 能否用于其他机器？

**方法可以复用。** 遇到类似问题时，可先识别导致崩溃的指令，再针对目标 CPU 重建内置运行时和原生依赖，核对系统库版本，最后在真实硬件上测试。

**当前二进制只在一种真实配置上得到验证。** 支持 SSSE3 且系统库兼容的其他旧款 Linux x86-64 机器可以尝试。同样支持 SSSE3 的机器仍可能因 CPU、JIT 生成的机器码或系统库版本不同而出现差异。缺少 SSSE3 的处理器、32 位系统、Windows、macOS 和 OpenCode 桌面应用均超出本构建的范围。

本项目基于 [JoeJoeflyn/opencode-core2](https://github.com/JoeJoeflyn/opencode-core2) 的 Core 2 构建方案。参见[署名和许可证](NOTICE.md)。
