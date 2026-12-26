# 日常使用

## 运行命令

下面的命令都在 wKernel64 文件夹里用 PowerShell 运行。

| 想做的事 | 命令 |
|---|---|
| 进入 Ubuntu | `.\ubuntu.ps1` |
| 只运行一条命令 | `.\ubuntu.ps1 /bin/bash -c "uname -a"` |
| 用另一个系统目录 | `.\out\wkernel64.exe --rootfs D:\别的目录 /bin/bash -il` |

**要运行的程序写完整路径，而且不能直接是脚本。** 最省事的是交给 bash：

```powershell
.\ubuntu.ps1 /bin/bash -c "apt update"
.\ubuntu.ps1 /bin/bash /root/a.sh
```

**第二套 Ubuntu**：先运行 `.\tools\fetch-ubuntu.ps1 -To D:\别的目录`，再用表里最后一行的命令。自己用 7-Zip 或 tar 解压的系统不能直接用，因为缺少记录符号链接的文件。

**同时开两个窗口**：可以，两边用的是同一套文件，但各是一个独立的会话：`ps`、`kill` 看不到另一个窗口里的程序，`flock` 文件锁在两个窗口之间也不起作用。不要在两边同时运行同一个数据库或服务。这种用法没有专门测试过。

## 装软件

用 `apt`，和平常的 Ubuntu 一样。Ubuntu Base 是最小的系统，刚装好时没有 `python3`、`curl`，也没有编辑器，要自己装。

下载慢的话，换成离你近的镜像。把 `镜像地址` 换成真的，再运行：

```bash
sed -i -E 's#http://(archive|security)\.ubuntu\.com/ubuntu/#http://镜像地址/ubuntu/#' /etc/apt/sources.list.d/ubuntu.sources
apt update
```

先用 `http://` 的地址；`https://` 的要先装 `ca-certificates`。

## 键盘

| 按键 | 作用 |
|---|---|
| Ctrl+C | 中断正在运行的程序 |
| Ctrl+Z | 暂停它，再用 `fg` 或 `bg` 继续 |
| Ctrl+D | 结束输入；在空的命令行上按，就是退出 Ubuntu |

## 没有 systemd

第一个进程就是 bash，所以 `systemctl` 用不了，服务也不会自动启动。需要的服务直接运行它的程序，例如装了 nginx 以后运行 `/usr/sbin/nginx`（nginx 本身没有测试过）。

退出 bash 或关掉窗口时，**里面所有的程序都会马上结束**，包括后台的服务和用 `nohup` 启动的。要让服务一直运行，就让这个窗口开着。
