<p align="center">
  <a href="README.md">English</a> · <strong>Tiếng Việt</strong> · <a href="README.zh-CN.md">简体中文</a>
</p>

# OpenCode trên Pentium E6700

Dự án này giúp chạy **OpenCode 2.1.2 trên một máy Pentium E6700** dùng Linux Mint 22.3 Xfce và glibc 2.39. Máy có tập lệnh SSSE3 nhưng thiếu SSE4.1, SSE4.2, POPCNT và AVX.

## Dự án đã làm gì?

OpenCode là ứng dụng chạy trong terminal, được đóng gói cùng Bun để thực thi JavaScript. Khi bản chính thức gọi lệnh `POPCNT`, CPU trên máy thử không thực hiện được lệnh đó và Linux dừng chương trình với lỗi `SIGILL` (lệnh không hợp lệ). Dự án biên dịch lại Bun cùng bộ máy JavaScriptCore với cấu hình Core 2, rồi nhúng runtime này vào OpenCode. GitHub Actions tự động build và đóng gói, nên máy cũ chỉ cần tải kết quả về để chạy thử.

Bản build mới mở được giao diện nhưng vẫn từng crash ở lệnh `ROUNDSD` thuộc SSE4.1. Launcher hiện giữ tầng JIT cơ bản mà giao diện terminal cần và tắt hai tầng tối ưu DFG/FTL. Cấu hình này có thể làm một số tác vụ JavaScript chậm hơn.

## Ba lớp tương thích

| Lớp | Thay đổi kỹ thuật |
| --- | --- |
| Mã máy biên dịch sẵn | `BUN_CORE2_BUILD=1` chọn `-march=core2` thay cho `-march=nehalem` trên Linux x86-64. libspng dùng bộ lọc SSSE3. Với cấu hình glibc này, Highway bỏ các target SSE4 và mới hơn. |
| Mã máy sinh khi chạy | Cờ compiler không kiểm soát mã do JIT sinh. GDB bắt được `ROUNDSD` sau khi TUI đã mở. Launcher tắt DFG/FTL và giữ JIT cơ bản để `bun:ffi` có thể gọi thư viện của OpenTUI. Bản vá hiện tại chưa sửa bộ sinh lệnh làm tròn JavaScriptCore. |
| Thư viện Linux | Pipeline dùng `readelf` để kiểm tra cả hai binary không yêu cầu symbol glibc vượt ngưỡng 2.39. Bản đã thử yêu cầu tối đa 2.38. Khi chuyển distro, vẫn cần đối chiếu các thư viện ELF đi kèm. |

CI dùng Bun 1.4.2 để cài các dependency theo lockfile của OpenCode. Bun 1.4.4 dùng cho biên dịch và bytecode, còn runtime Core 2 được nhúng qua `BUN_COMPILE_EXECUTABLE_PATH`. QEMU kiểm tra tập lệnh trước khi đóng gói. Máy thật kiểm tra tiếp checksum, khả năng khởi động và hành vi TUI. [Sơ đồ pipeline và phân tích kỹ thuật bằng tiếng Anh](docs/architecture.md)

## Kết quả kiểm chứng

| Môi trường | Kết quả |
| --- | --- |
| GitHub Actions và QEMU mô phỏng Core 2 | Bun vượt qua smoke test, OpenCode in đúng phiên bản khi SSE4, POPCNT và AVX bị tắt. |
| Kiểm tra binary | Hai binary trong lượt build đã thử yêu cầu tối đa symbol `GLIBC_2.38`. |
| Pentium E6700 thật | Checksum khớp. Bun qua các kiểm tra Unicode, mã hóa, nén, JIT, WASM, SQLite, HTTP và tiến trình con. OpenCode chạy được `--version`, `--help` và mở giao diện terminal. |
| Pentium E6700 với launcher đã điều chỉnh | Giao diện chạy 100 giây trong terminal kiểm thử mà không gặp lại crash. |

Các kết quả trên xác nhận khả năng khởi động và chạy các kiểm tra đã nêu. Hội thoại với provider, gọi tool từ OpenCode và độ ổn định dài hạn chưa được kiểm chứng đầy đủ. [Lượt build đã kiểm tra](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/runs/47548320250)

## Tải và chạy thử

Tải artifact `opencode-linux-x64-ssse3` từ một lượt thành công của [GitHub Actions](https://github.com/thinh1234-cyber/older-opencode-cpu/actions/workflows/build-ssse3.yml). Artifact có thời hạn bảy ngày. Nếu đã hết hạn, chạy lại workflow để tạo file mới. Giải nén ZIP, sau đó chạy các lệnh sau từ thư mục chứa tarball:

```bash
mkdir -p "$HOME/.local/share/opencode-ssse3/2.1.2"
tar -xzf opencode-linux-x64-ssse3.tar.gz -C "$HOME/.local/share/opencode-ssse3/2.1.2"
cd "$HOME/.local/share/opencode-ssse3/2.1.2"
bash verify-artifact.sh
```

Mở giao diện bằng binary vừa giải nén để kiểm tra:

```bash
BUN_JSC_useDFGJIT=false BUN_JSC_useFTLJIT=false \
  OPENCODE_DISABLE_AUTOUPDATE=1 ./opencode --standalone
```

OpenTUI dùng `bun:ffi`, nên cần giữ JIT cơ bản. Nếu đặt `BUN_JSC_useJIT=false` để tắt toàn bộ JIT, giao diện sẽ không khởi động. Sau khi kiểm tra thành công, có thể cài launcher:

```bash
bash install-launcher.sh "$PWD"
hash -r
type -a opencode
opencode --version
```

Script kiểm tra checksum và phiên bản, sao lưu launcher cũ nếu có rồi trỏ tới bản mới. Nếu `opencode` vẫn crash nhưng `./opencode --version` chạy được, xem `type -a opencode` để xác định bản nào đang được ưu tiên trong `PATH`. Đặt `~/.local/bin` trước thư mục chứa bản cũ. Bản artifact đời đầu có thể dùng [script kiểm tra](scripts/verify-artifact.sh) và [script cài](scripts/install-launcher.sh) từ repo, truyền thư mục đã giải nén làm đối số. Xem thêm [hướng dẫn dọn file](docs/cleanup.md).

## Build lại từ source

Dùng host Ubuntu 24.04 x86-64 và các gói hệ thống trong [workflow](.github/workflows/build-ssse3.yml), cùng Rustup. Chọn một thư mục build mới:

```bash
WORK="$HOME/opencode-ssse3-build"
# Đưa Bun 1.4.2 lên đầu PATH trước bước này:
bash scripts/prepare-opencode.sh "$WORK"
# Sau đó chuyển sang Bun 1.4.4:
bash scripts/build-ssse3.sh "$WORK"
bash scripts/package-ssse3.sh "$WORK"
```

File đầu ra là `$WORK/opencode-linux-x64-ssse3.tar.gz`. Pipeline ghim OpenCode 2.1.2, Bun 1.4.4 và WebKit/JavaScriptCore, dùng LLVM 23.1.1 và Rust nightly-2026-09-15. Các bản vá chọn `-march=core2`, dùng đường xử lý SSSE3 của libspng, loại các target mới hơn khỏi Highway cho cấu hình này và cho phép nhúng Bun đã build lại. Xem [revision và bản vá](README.md#rebuild-from-source).

## Có áp dụng được rộng hơn không?

**Cách làm có thể tái sử dụng.** Với ứng dụng gặp lỗi tương tự, có thể xác định lệnh gây crash, build lại runtime và thư viện native cho CPU đích, kiểm tra thư viện hệ thống rồi chạy thử trên máy thật.

**Binary hiện mới được xác nhận trên một cấu hình.** Các máy Linux x86-64 cũ có SSSE3 và thư viện hệ thống tương thích là ứng viên để kiểm thử. Hai máy cùng có SSSE3 vẫn có thể gặp kết quả khác do CPU, mã máy do JIT sinh ra hoặc phiên bản thư viện. CPU thiếu SSSE3, hệ 32-bit, Windows, macOS và OpenCode Desktop nằm ngoài phạm vi bản build này.

Dự án phát triển từ công thức Core 2 của [JoeJoeflyn/opencode-core2](https://github.com/JoeJoeflyn/opencode-core2). Xem [ghi công và giấy phép](NOTICE.md).
