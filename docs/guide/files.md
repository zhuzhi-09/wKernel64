# 和 Windows 交换文件

## 从 Windows 看 Ubuntu 的文件

整个 Ubuntu 就是 wKernel64 文件夹里的 `ubuntu` 目录，用资源管理器可以直接打开：

| Ubuntu 里 | Windows 上 |
|---|---|
| `/root`（主目录） | `ubuntu\root` |
| `/tmp` | `ubuntu\tmp` |
| `/etc` | `ubuntu\etc` |

把文件复制进去，Ubuntu 里马上能看到；反过来也一样。从 Windows 放进去的文件，属主是 `root`，权限是 `755`。需要别的权限时在 Ubuntu 里改，例如 SSH 私钥要 `chmod 600`。

> [!WARNING]
> **系统目录里的文件，只看不改。** 用 Windows 的程序改 `etc`、`usr` 里的东西，可能丢掉权限和属主，或者把换行符改成 Windows 的，让程序出错。放文件用 `root` 或 `tmp`。

## 从 Ubuntu 看 Windows 的文件

没有 WSL 里 `/mnt/c` 那样现成的入口，要用的文件先复制到 `ubuntu` 目录里。

## 文件名的大小写

Linux 允许只有大小写不同的名字。在 Ubuntu 里用 `mkdir` 新建的目录支持这样。

系统自带的目录（包括 `/root`、`/tmp` 本身）和从 Windows 复制进来的文件夹不支持：那里 `Foo` 和 `foo` 是同一个文件，后写的会盖掉先写的。编译大的源码时，先 `mkdir` 一个新目录，在里面用 `git clone` 或 `tar` 解开。

Windows 不允许的字符，例如冒号，在 Windows 上会显示成别的样子，在 Ubuntu 里是正常的。

## 符号链接

符号链接记在 `ubuntu\.wkernel-symlinks.tsv` 里，在 Windows 上看不到。

- **不要删、也不要改这个文件。** 删了以后，`.\ubuntu.ps1` 会以为还没有装，重新下载 Ubuntu 盖在原来的目录上，装过的软件会坏掉。
- **不要用资源管理器移动、改名、复制或删除含有符号链接的文件夹**，例如 Python 的 venv、`node_modules`，链接不会跟着走。这些操作在 Ubuntu 里用 `mv`、`cp -a`、`rm` 做；要拿到 Windows 上，先用 `tar` 打包。
