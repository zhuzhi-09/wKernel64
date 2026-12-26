---
lastUpdated: false
editLink: false
---

# 网络

不用设置就能上网。默认和 Windows 共用地址和端口：在 Ubuntu 里开一个网页服务，Windows 的浏览器用 `http://127.0.0.1:端口` 就能打开。

- 服务监听所有地址（`0.0.0.0`）时，**局域网里的其他电脑也可能连得上**，要看 Windows 防火墙是否允许。只给自己用的服务，让它监听 `127.0.0.1`。
- 不要让 Windows 和 Ubuntu 用同一个端口。多数时候后启动的那个会提示端口被占用，但有时两边都不报错，打开的却是另一边的服务。想分开，用下面的 `nat`。
- DNS 服务器跟随 Windows，每次启动时写进 `/etc/resolv.conf`。想用自己的，改的时候要把第一行 `# Written by x86dbt from the Windows settings` 一起删掉，否则下次启动会重新写。

## 网络模式

<!--@include: ../../README.md#network-->

例如，用 `nat` 启动：

```powershell
$env:X86DBT_NET = 'nat'
.\ubuntu.ps1
```

只对当前的 PowerShell 窗口有效。变回来用 `Remove-Item Env:X86DBT_NET`。

值要用小写。启动时看到 `[net] unknown` 或 `[net] Windows does not have the address`，说明没有生效，用的仍是默认模式；提示里提到的 `network.ps1` 不在这个仓库里。
