# 出了问题

| 现象 | 怎么办 |
|---|---|
| 提示“禁止运行脚本” | 在这个窗口里先运行 `Set-ExecutionPolicy -Scope Process Bypass -Force`，再运行原来的命令。只对这个窗口有效 |
| `No C++ build tools found` | 没有装 Visual Studio 2022 或 Build Tools 的“使用 C++ 的桌面开发”。装在特别的位置时，把 `WK_MSVC` 设成 `…\VC\Tools\MSVC\<版本号>`，`WK_WINSDK` 设成 `…\Windows Kits\10` |
| `SHA-256 mismatch` | 下载的 Ubuntu 不完整或被改过，再运行一次会重新下载 |
| 下载或解压到一半断了 | 再运行一次 `.\ubuntu.ps1` |
| `Python 3 is needed to unpack the archive` | 没有装 Python 3，或者它不在 PATH 里。微软商店装的不行，要从 python.org 安装并勾选加入 PATH，再打开新的 PowerShell 窗口 |
| `systemctl` 用不了 | 没有 systemd，直接运行服务的程序 |
| 程序提示 `Function not implemented` | 用到了没有实现的系统调用，见下面 |
| 端口被占用 | Windows 上有程序用着它。关掉那个，或者用 [`nat`](../guide/network.md) |
| `Windows is nearly out of memory`，然后整个 Ubuntu 退出 | Windows 的内存快用完了，它结束了自己。关掉一些程序再试 |
| 杀毒软件报警 | 它在运行时生成代码，还会克隆自己，容易被怀疑。源码是公开的，不放心可以自己看、自己编译 |

## 看缺了什么

先退出 Ubuntu，再这样启动：

```powershell
$env:X86DBT_MISSING = '1'
.\ubuntu.ps1
```

碰到没有实现的系统调用时会打印 `unimplemented syscall`，或者末尾是 `-> -38` 的 `refused`。其他的 `refused` 行多数是正常的，不代表有问题。关掉用 `Remove-Item Env:X86DBT_MISSING`。

## 报告问题

到 [GitHub](https://github.com/zhuzhi-09/wKernel64/issues) 上提，写清楚运行了什么命令、看到了什么，最好附上打开 `X86DBT_MISSING` 时的输出。公开之前先看一遍，去掉个人信息。

## 重来一遍

Ubuntu 弄坏了的话，先退出所有打开的 Ubuntu，把 `ubuntu\root` 等目录里要留的文件复制出来，再删掉整个 `ubuntu` 目录（确认删干净了），下次运行会重新下载。**里面的软件和文件会全部丢失。**
