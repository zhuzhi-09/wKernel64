<img src="docs/public/logo.svg" alt="" width="96" align="right">

# wKernel64

**[使用手册](https://zhuzhi-09.github.io/wKernel64/)**

*A Linux "kernel" that is an ordinary Windows program. `wkernel64.exe` runs unmodified x86_64 Linux programs and distributions (tested: Ubuntu 24.04) without WSL, without a virtual machine, without a driver and without administrator rights. It translates the machine code only where it must and answers the Linux system calls itself. Experimental; not a sandbox. The documentation is in Chinese; notes in English are in [docs/x86dbt-notes.md](docs/x86dbt-notes.md).*

在 Windows 上直接运行 x86_64 的 Linux 程序和发行版。它只是一个普通的 exe：不用 WSL，不用虚拟机和 Hyper-V，不装驱动，不要管理员权限。目前只在 Ubuntu 24.04 上测试过。

```
PS> .\ubuntu.ps1
root@localhost:~# apt update && apt install python3
root@localhost:~# python3 --version
Python 3.12.3
```

**这是实验性质的项目。** 日常命令、`apt`、Python、多线程程序能用，但它不是完整的 Linux，会碰到没有实现的东西。

> ⚠️ **它不是沙箱。** 里面的程序以你的 Windows 用户身份运行。那里的 `root` 只是一个数字，没有 Windows 管理员权限；但反过来，也没有东西阻止一个有意作恶的程序访问你能访问的一切。不要用它运行不信任的程序。

## 快速开始

<!-- #region start -->

需要：

- 64 位 Windows（只在 Windows 11 上测试过），处理器要支持 AVX2（更旧的没有试过）
- Visual Studio 2022 或它的 Build Tools，勾选“使用 C++ 的桌面开发”（含 Windows SDK）
- git（第一次编译时取 [Zydis](https://github.com/zyantific/zydis)）、Python 3（解压 Ubuntu 用），都要在 PATH 里

```powershell
git clone https://github.com/zhuzhi-09/wKernel64.git
cd wKernel64
.\ubuntu.ps1
```

第一次会自动编译 `out\wkernel64.exe`，再从 Ubuntu 官网下载约 29 MB 的 Ubuntu Base（核对 SHA-256），解压到 `ubuntu\`。之后运行同一条命令，直接进入 bash。

```powershell
.\ubuntu.ps1 /bin/bash -c "uname -a"                     # 运行一条命令
.\out\wkernel64.exe --rootfs D:\别的根目录 /bin/bash -il    # 直接用程序
```

如果提示脚本被禁止运行，用 `powershell -ExecutionPolicy Bypass -File .\ubuntu.ps1`。如果找不到编译器，见 [build.ps1](build.ps1) 开头的 `WK_MSVC`、`WK_WINSDK`。

<!-- #endregion start -->

## 能用的

<!-- #region works -->

| 方面 | 有什么 |
|---|---|
| 进程 | `fork`、`execve`、信号、进程组、作业控制（Ctrl+C、Ctrl+Z、`fg`、`bg`） |
| 线程 | pthread、futex（包括跨进程）、发给指定线程的信号、`pthread_cancel` |
| 终端 | Windows 控制台；伪终端（`/dev/ptmx`），`script` 可用 |
| 文件 | 权限位、属主、符号链接和硬链接、文件锁、命名管道、共享映射、inotify、区分大小写的新目录 |
| 网络 | TCP、UDP、Unix socket、epoll、IPv4 组播、DNS；`apt update`、`apt install` |
| 系统信息 | `/proc`、`/sys` 里常用的部分，数值是真实的；`ps`、`top`、`htop` 可用 |

`apt` 装过并用过的有 jq、python3、less、file 等。

<!-- #endregion works -->

## 速度

<!-- #region speed -->

同一台机器上，各取 3 次中最快的（“启动一个程序”是 10 次），单位毫秒（2026-12-23）。对比的是 [apk2win](https://github.com/zhuzhi-09/apk2win) 里较早的做法：同版本的 arm64 Ubuntu，全部指令由 dynarmic 翻译。

| 项目 | wKernel64（x86_64） | arm64 + dynarmic | wKernel64 快 |
|---|---:|---:|---:|
| bash 循环 30 万次 | 1239 | 3227 | 2.6 倍 |
| perl 循环 300 万次 | 190 | 674 | 3.5 倍 |
| perl 正则，40 万行 | 132 | 514 | 3.9 倍 |
| sha256sum，64 MB | 112 | 701 | 6.3 倍 |
| gzip，8 MB 文本 | 274 | 716 | 2.6 倍 |
| sort，40 万行 | 306 | 1108 | 3.6 倍 |
| 启动一个程序 | 27 | 55 | 2.1 倍 |
| 20 次 fork | 240 | 620 | 2.6 倍 |
| find /usr | 219 | 399 | 1.8 倍 |

右边那种做法单独放在 [wKernel-AArch64](https://github.com/zhuzhi-09/wKernel-AArch64)，适合必须运行 arm64 程序的时候。

纯计算的小测试（`tests/bench.c`，每项取 5 遍里最快的一遍再相加，不含第一遍的翻译时间）运行 5 次，结果是 184–222 毫秒，同样的代码编成 Windows 程序是 187 毫秒。其中排序和内存两项快在 Linux 那边的 C 库；不靠 C 库的项目，有的慢 20% 多。没有和 WSL 比较过。

<!-- #endregion speed -->

## 原理

<!-- #region how -->

同是 x86_64，多数指令可以原样运行，但不能完全不管：Linux 的 `syscall` 会直接进到 Windows 内核，Linux 线程用的 `fs`/`gs` 也和 Windows 冲突。

- **翻译**（`dbt.cpp`）：按基本块复制代码，只改写 `syscall`、`fs:`/`gs:` 访问、相对地址和跳转。翻译结果只在内存里，`fork` 出来的进程直接继承，启动新程序时重新翻译。
- **系统调用**（`linux_*.inc`）：由 Windows 的功能实现。`fork` 用 ntdll 里没有公开文档的 `RtlCloneUserProcess`，写时复制；`execve` 留在原进程里。
- **socket 和伪终端**：Winsock 在克隆出来的进程里不能用，所以会话的第一个进程持有全部 socket，其他进程请它代办。

更多细节（英文）：[docs/x86dbt-notes.md](docs/x86dbt-notes.md)。

<!-- #endregion how -->

### 网络模式

<!-- #region network -->

环境变量 `X86DBT_NET`：

- 不设：和 Windows 共用地址和端口。
- `nat`：Linux 有自己的地址 10.0.2.15，Windows 是 10.0.2.2，同一端口两边都能用。Windows 从 127.77.0.2 访问里面的 TCP 服务；只监听 127.0.0.1 的服务要用 127.77.0.1。局域网里的其他电脑访问不到。
- `bridge <地址>`：用网卡上另加的一个地址，局域网能直接访问。加地址要自己做，需要管理员权限。

三种模式下外网连接都由 Windows 建立。

<!-- #endregion network -->

## 不能用的和已知的问题

<!-- #region limits -->

- 没有内核模块，没有 `ptrace`（所以 `strace`、`gdb` 不能用），`/dev` 里只有常用的几个设备。第一个进程就是 bash，没有 systemd。
- 只支持 64 位程序。图形程序和容器没有试过。
- 没有 netlink（`ip` 命令因此不能用）；网络模式和组播只有 IPv4。
- inotify 没有“打开”“读取”类事件，“写完关闭”是推测出来的；`signalfd` 对重复的信号只报一次。
- 有些系统调用没有实现，例如 `preadv2`、`clone3`（glibc 会自己换用别的）。设 `X86DBT_MISSING=1` 会打印碰到了哪些。
- 系统调用收到无效的地址时，只有几个常见的会返回 `EFAULT`，其他的会让那个进程直接退出。
- `eventfd` 用 socket 传给别的进程后是共享的，只靠 `fork` 继承的则各有一份。
- `RtlCloneUserProcess` 没有公开文档，Windows 更新后有可能失效。
- `tests/test-threads.c` 里“停止和继续”一项偶尔失败，原因还没查。
- 杀毒软件可能会怀疑它：它在运行时生成并执行代码，还会克隆自己。

<!-- #endregion limits -->

## 测试

<!-- #region tests -->

```powershell
.\ubuntu.ps1 /bin/bash -c "apt-get update && apt-get install -y python3"
.\tests\run.ps1
```

设置了 `WK_NDK`（安卓 NDK 的目录，用来编译静态的 Linux 程序）时，会多跑用 C 写的几组测试。

<!-- #endregion tests -->

## 源码里为什么有安卓的东西

这个引擎从 [apk2win](https://github.com/zhuzhi-09/apk2win)（在 Windows 上运行安卓应用）里拆出来，那边用它启动整个安卓 16。`linux_binder.inc`、`linux_gl.inc`、`linux_windows.inc`、`linux_android.inc` 等文件是为安卓写的，运行普通 Linux 时不会用到；它们和公共部分交织在一起，所以一起保留。`src/generated/gl-host.inc` 是由 apk2win 的脚本生成的，这里直接放了结果。安卓系统本身和它的安装方法不在这个仓库里。

引擎以 apk2win 的 `experiments/x86dbt` 为准，改动先在那里做，再同步到这里。欢迎在这里提问题和补丁，合入时会先放到那边。

拆出来之前的提交历史都保留着，早期提交里能看到安卓那部分。环境变量和日志里的 `X86DBT` 是它原来的名字。

## 许可证

[Apache License 2.0](LICENSE)。第三方组件见 [NOTICE](NOTICE)。Ubuntu 是 Canonical Ltd. 的商标，本项目和 Canonical 没有关系。
