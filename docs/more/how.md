---
lastUpdated: false
editLink: false
---

# 原理

<!--@include: ../../README.md#how-->

## 和别的做法比

| | 怎么运行 Linux 程序 |
|---|---|
| WSL 2、虚拟机 | 真的 Linux 内核，跑在虚拟机里 |
| WSL 1 | Windows 内核里的驱动回答系统调用 |
| wKernel64 | 普通程序，自己回答系统调用。因为在用户态，`syscall` 指令要先改写掉 |
| Wine | 反过来：在 Linux 上运行 Windows 程序 |
