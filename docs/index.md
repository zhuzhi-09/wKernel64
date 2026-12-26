---
layout: home
title: 使用手册
titleTemplate: wKernel64
hero:
  name: wKernel64
  text: 在 Windows 上直接运行 Linux 程序
  tagline: 一个普通的 exe。不用 WSL，不用虚拟机，不装驱动，不要管理员权限。
  image:
    src: /hero.svg
    alt: 一个终端窗口，Ubuntu 里 fastfetch 的输出
  actions:
    - theme: brand
      text: 快速开始
      link: /guide/start
    - theme: alt
      text: 能用什么
      link: /help/works
    - theme: alt
      text: 原理
      link: /more/how
features:
  - title: 原版的 Ubuntu
    details: 直接用官网的 Ubuntu Base 24.04，程序不用改，也不用重新编译。别的软件用 apt 装，Python、多线程程序都能用。
  - title: 多数代码原样执行
    details: 只改写必须改的几种指令，纯计算的小测试和 Windows 原生程序差不多快。启动程序要重新翻译，一次约 27 毫秒。
  - title: 文件就在旁边
    details: 整个系统是一个普通文件夹，用资源管理器就能放进、取出文件。
---

> [!WARNING]
> **这是实验项目，不是沙箱。** 它不是完整的 Linux，会碰到没有实现的东西；里面的程序以你的 Windows 用户身份运行，不要用它运行不信任的程序。
>
> 目前没有现成的 exe 可以下载，第一次运行时会在你的电脑上编译，要先装好 Visual Studio 2022 的 C++ 工具、git 和 Python 3，见[快速开始](./guide/start.md)。
