# 更新和卸载

## 更新

先退出 Ubuntu，然后：

```powershell
git pull
.\build.ps1
```

Ubuntu 里的软件和文件会保留。Ubuntu 自己的更新用 `apt update` 和 `apt upgrade`。

## 卸载

先退出所有打开的 Ubuntu，再删掉整个 wKernel64 文件夹就行。没有在 Windows 里安装服务或驱动。**Ubuntu 在里面的 `ubuntu` 目录，会一起删除**，要留的文件先复制出来。

Windows 防火墙弹窗问过的话，还会留下名为 `wkernel64` 的入站规则，一般是两条，可以在“高级安全 Windows Defender 防火墙”里手动删。
