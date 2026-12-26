---
lastUpdated: false
editLink: false
---

# 编译和测试

## 编译

`ubuntu.ps1` 第一次运行时会自动编译。改了源码以后，先退出所有打开的 Ubuntu（否则 exe 被占用，写不进去），再运行：

```powershell
.\build.ps1
```

结果是 `out\wkernel64.exe`。它只用 Windows 自带的 DLL，旁边不用放别的文件；`out` 里的 `.obj` 是编译的中间文件，可以删。

## 测试

<!--@include: ../../README.md#tests-->

测试默认在你平时用的 `ubuntu` 里进行，会写它的 `/tmp`，并临时添加、删除一个测试软件包和一个测试用户。不想动它，用 `.\tests\run.ps1 -Rootfs D:\另一个Ubuntu目录`。
