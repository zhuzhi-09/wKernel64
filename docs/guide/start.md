---
lastUpdated: false
editLink: false
---

# 快速开始

<!--@include: ../../README.md#start-->

## 进去以后

看到 `root@localhost:~#` 就是进到 Ubuntu 里了，和平常的 Ubuntu 一样用。先更新软件列表，再装需要的东西：

```bash
apt update
apt install -y python3 vim
```

装 `python3` 时可能会用英文问你所在的地区和城市，用来设置时区：输入数字再按回车，例如先选 `Asia`，再选 `Shanghai`。不想被问，就在命令前面加上 `DEBIAN_FRONTEND=noninteractive`，时区会是 UTC。

输入 `exit` 或按 Ctrl+D 退出，窗口回到 PowerShell。装好的软件和文件都会留着。

接下来：[日常使用](./use.md)、[和 Windows 交换文件](./files.md)。
